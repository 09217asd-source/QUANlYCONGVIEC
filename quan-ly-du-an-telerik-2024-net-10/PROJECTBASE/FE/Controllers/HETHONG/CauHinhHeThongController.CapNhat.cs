using FE.Helpers;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using System.IO.Compression;
using System.Net.Http.Headers;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace FE.Controllers.QuanLyHeThong
{
    // 11/12/2026 — QUẢN TRỊ CẬP NHẬT & PHỤC HỒI HỆ THỐNG (không tạo controller FE mới: partial của Cấu hình hệ thống).
    // Chức năng thuộc NHÓM QUYỀN HỆ THỐNG: mã «cauhinhhethong_capnhathethongcontroller» (SYS_MENU — DOCUMENTS/HeThong/capnhat_hethong_quyen_11-12.sql);
    // admin (và CapNhat:TaiKhoanQuanTri) có quyền mặc định, người khác theo Phân quyền: Xem = xem trạng thái/lịch sử/log · Thêm = tải gói lên ·
    // Cập nhật = cài đặt / rollback / sửa chữa. BE kiểm lại từng lệnh (BE/Helper/CapNhat/CapNhatApi.cs).
    //  - GET  /CauHinhHeThong/CapNhatHeThong        màn quản trị (Views/HeThong/CauHinhHeThong/CapNhatHeThong.cshtml + wwwroot/js/sb-capnhat-hethong.js)
    //  - GET/POST /CauHinhHeThong/CapNhatApi/{lệnh}  chuyển thẳng (luồng, không đệm) tới BE api/system/updates/{lệnh} kèm phiên đăng nhập
    //  - POST /CauHinhHeThong/CapNhatFE              CÀI TẠI CHỖ phần FE: FE tải tệp FE của gói từ BE → chép đè thư mục FE (sao lưu để hoàn tác) → báo BE
    // Hướng dẫn: DOCUMENTS/HeThong/HuongDan_CapNhat_KhongGianDoan_11-12.md
    public partial class CauHinhHeThongController
    {
        public const string MA_CAP_NHAT = "cauhinhhethong_capnhathethongcontroller";
        private static readonly Regex _cnLenh = new(@"^(status|history|upload|repair|trien-khai|khoa/tao|khoa/[A-Za-z0-9]{1,20}/thu-hoi|\d{1,9}/(deploy|rollback|repair|logs|duyet|huy-lich))$", RegexOptions.Compiled);

        /// <summary>Quyền chức năng Cập nhật &amp; Phục hồi (nhóm Hệ thống). Đang «làm thay» → không quyền.</summary>
        private MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen QuyenCapNhat()
        {
            var q = new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen { ControllerName = MA_CAP_NHAT };
            var u = _contextAccessor.HttpContext?.User?.Identity?.Name?.Trim();
            if (string.IsNullOrEmpty(u) || !string.IsNullOrEmpty(Request.Cookies[FE.Helpers.Common.COOKIE_LAMTHAY])) return q;
            var cfg = HttpContext.RequestServices.GetService<IConfiguration>();
            var ds = cfg?.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (ds == null || ds.Count == 0) ds = new() { "admin" };
            if (ds.Any(x => x!.Equals(u, StringComparison.OrdinalIgnoreCase))) { q.IsXem = q.IsThem = q.IsCapNhat = true; return q; }
            try { var p = GetPhanQuyen(MA_CAP_NHAT); if (p != null) { q.IsXem = p.IsXem || p.IsThem || p.IsCapNhat; q.IsThem = p.IsThem; q.IsCapNhat = p.IsCapNhat; } } catch { }
            return q;
        }

        [HttpGet]
        public IActionResult CapNhatHeThong()
        {
            ViewBag.PHANQUYEN = GetPhanQuyen();
            var q = QuyenCapNhat();
            ViewBag.LaQuanTri = q.IsXem;
            ViewBag.QuyenCapNhat = q;
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cấu hình hệ thống", Url = "/CauHinhHeThong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cập nhật & Phục hồi", Url = "#", IsActive = true }
            };
            return View("~/Views/HeThong/CauHinhHeThong/CapNhatHeThong.cshtml");
        }

        [HttpGet, HttpPost]
        [Route("CauHinhHeThong/CapNhatApi/{*lenh}")]
        [DisableRequestSizeLimit]
        [RequestFormLimits(MultipartBodyLengthLimit = long.MaxValue, ValueLengthLimit = int.MaxValue)]
        public Task<IActionResult> CapNhatApi()
        {
            // KHÔNG nhận tham số: có tham số thì MVC dựng bộ đọc giá trị form → đọc hết thân multipart trước khi chuyển tiếp
            // (lỗi «Sent 0 request content bytes» khi tải lên). Lệnh lấy thẳng từ route.
            var huy = HttpContext.RequestAborted;
            var lenh = (RouteData.Values["lenh"]?.ToString() ?? "").Trim('/');
            if (!_cnLenh.IsMatch(lenh)) return Task.FromResult<IActionResult>(BadRequest("Lệnh không hợp lệ."));
            var q = QuyenCapNhat();
            bool duoc = lenh is "status" or "history" or "trien-khai" || lenh.EndsWith("/logs") ? q.IsXem : lenh == "upload" ? q.IsThem : q.IsCapNhat;
            if (!duoc) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền chức năng «Cập nhật & Phục hồi hệ thống» (nhóm Hệ thống) cho thao tác này."));
            var url = "system/updates/" + lenh + (HttpMethods.IsGet(Request.Method) ? Request.QueryString.Value : "");
            HttpContent? than = null;
            if (HttpMethods.IsPost(Request.Method))
            {
                than = new StreamContent(Request.Body, 1 << 16);
                if (!string.IsNullOrEmpty(Request.ContentType)) than.Headers.TryAddWithoutValidation("Content-Type", Request.ContentType);
                else than.Headers.TryAddWithoutValidation("Content-Type", "application/json");
                if (Request.ContentLength.HasValue) than.Headers.ContentLength = Request.ContentLength;
            }
            return LuongBE(url, null, huy, true, than);
        }

        public sealed class LenhFEVao
        {
            public string? Ma { get; set; }
            public string? Lenh { get; set; }
            public int Id { get; set; }
            public List<int>? Ids { get; set; }
        }

        private HttpClient ClientBE()
        {
            var c = FE.Helpers.Common.TaoClient();
            c.Timeout = TimeSpan.FromMinutes(10);
            c.BaseAddress = new Uri(FE.Helpers.Common.CauHinh("BEUrl"));
            c.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", FE.Helpers.Common.Token(new InMemoryCache().Get<string>(GetUserName() + "_info")));
            var h = Request.Host.Host; if (!string.IsNullOrWhiteSpace(h)) c.DefaultRequestHeaders.TryAddWithoutValidation("X-SB-Host", h);
            return c;
        }

        /// <summary>CÀI TẠI CHỖ — phần FE (trang quản trị gửi khi BE đang chờ FE): ap-dung / sua / hoan-tac trên chính thư mục FE này.
        /// 12/12/2026: lõi chuyển sang FE/Helpers/CapNhatTaiChoFE.cs (dùng chung với tác tử FE — mỗi mã lệnh chỉ làm một lần).</summary>
        [HttpPost]
        [Route("CauHinhHeThong/CapNhatFE")]
        public async Task<IActionResult> CapNhatFE([FromBody] LenhFEVao yc, CancellationToken huy)
        {
            if (!QuyenCapNhat().IsCapNhat) return StatusCode(403, "Bạn chưa được phân quyền Cập nhật chức năng «Cập nhật & Phục hồi hệ thống».");
            if (string.IsNullOrWhiteSpace(yc?.Ma) || yc.Lenh is not ("ap-dung" or "sua" or "hoan-tac")) return BadRequest("Lệnh không hợp lệ.");
            var goc = HttpContext.RequestServices.GetRequiredService<IWebHostEnvironment>().ContentRootPath;
            var vd = HttpContext.RequestServices.GetRequiredService<IHostApplicationLifetime>();
            var kq = await FE.Helpers.CapNhatTaiChoFE.ThucHienAsync(goc, yc.Ma!, yc.Lenh!, yc.Id, yc.Ids, ClientBE,
                (id, ma) => $"system/updates/{id}/goi-fe?ma={Uri.EscapeDataString(ma)}", "system/updates/fe-xong", vd, huy);
            if (kq.DaLam) return Json(new { IsSuccess = true, Message = "Lệnh này FE đã làm.", Data = new { DaLam = true } });
            if (!kq.Ok && kq.Loi == "FE đang thực hiện lệnh khác.") return Json(new { IsSuccess = false, Message = kq.Loi });
            return Json(new { IsSuccess = kq.Ok, Message = kq.Ok ? kq.ChiTiet : kq.Loi, Data = new { kq.ChiTiet, kq.KhoiDongLai, kq.Log } });
        }

        /// <summary>12/12/2026 — «Kết nối tác tử FE»: xin BE một khoá tác tử (thu hồi khoá cũ) rồi lưu vào App_Data của FE — từ đó FE tự nhận lệnh cài
        /// mà không cần trang quản trị mở. Không ai nhìn thấy khoá.</summary>
        [HttpPost]
        [Route("CauHinhHeThong/CapNhatKetNoiTacTu")]
        public async Task<IActionResult> CapNhatKetNoiTacTu(CancellationToken huy)
        {
            if (!QuyenCapNhat().IsCapNhat) return StatusCode(403, "Bạn chưa được phân quyền Cập nhật chức năng «Cập nhật & Phục hồi hệ thống».");
            try
            {
                using var c = ClientBE();
                using var r = await c.PostAsync("system/updates/khoa/tac-tu", new StringContent("{}", System.Text.Encoding.UTF8, "application/json"), huy);
                var s = await r.Content.ReadAsStringAsync(huy);
                if (!r.IsSuccessStatusCode) return Json(new { IsSuccess = false, Message = "BE từ chối (HTTP " + (int)r.StatusCode + "): " + s });
                using var d = JsonDocument.Parse(s);
                if (!d.RootElement.TryGetProperty("IsSuccess", out var ok) || !ok.GetBoolean()) return Json(new { IsSuccess = false, Message = d.RootElement.TryGetProperty("Message", out var m) ? m.GetString() : "BE từ chối." });
                var khoa = d.RootElement.GetProperty("Data").GetProperty("Khoa").GetString();
                if (string.IsNullOrWhiteSpace(khoa)) return Json(new { IsSuccess = false, Message = "BE không trả khoá." });
                var goc = HttpContext.RequestServices.GetRequiredService<IWebHostEnvironment>().ContentRootPath;
                FE.Helpers.CapNhatTacTuFE.LuuKhoa(goc, khoa);
                return Json(new { IsSuccess = true, Message = "Đã kết nối tác tử FE — vài giây nữa FE báo «còn sống»." });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
