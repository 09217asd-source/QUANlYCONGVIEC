using Microsoft.AspNetCore.Mvc;
using System.Text.RegularExpressions;

namespace FE.Controllers.QuanLyHeThong
{
    // 15/12/2026 — «QUẢN LÝ KHO LƯU TRỮ & HIỆU NĂNG MÁY CHỦ» — ĐỢT 1 CHỈ ĐỌC (thiết kế DOCUMENTS/HeThong/ThietKe_LuuTru_DiDong_GiamSatMayChu_15-12.md).
    // Không tạo controller FE mới: partial của Cấu hình hệ thống. Quyền: SYS_MENU «cauhinhhethong_kholuutrucontroller» (nhóm Hệ thống, Xem);
    // admin / CapNhat:TaiKhoanQuanTri mặc định; không khi «làm thay». BE kiểm lại (BE/Helper/LuuTru/KhoLuuTruApi.cs).
    //  - GET /CauHinhHeThong/KhoLuuTru              màn riêng (cùng nội dung tab «Kho lưu trữ & Máy chủ» trong /CauHinhHeThong)
    //  - GET /CauHinhHeThong/KhoLuuTruApi/{lệnh}    chuyển tiếp tới BE api/system/kholuutru/{tong-quan|theo-nam|quet-tep|cat-xem|goi|tien-do|lich-su}
    //  - 15/12 CẤT KHO · DỌN · PHỤC HỒI: GET KhoLuuTruApi/quyen (thao tác được phép, để JS ẩn nút) · GET /CauHinhHeThong/KhoLuuTruTai?ten= (tải gói, quyền Thống kê)
    //    POST /CauHinhHeThong/KhoLuuTruGhi/{cat|xoa-goi|phuc-hoi|tai-len} (cất + xoá = Xoá; tải lên + phục hồi = Cập nhật) — BE kiểm lại từng thao tác.
    //  - 16/12 «TỐI ƯU KHO TỆP» (BE/Helper/KhoTep/KhoTepToiUu.cs, JS wwwroot/js/sb-khotep.js): GET KhoLuuTruApi/tep-trang-thai (Xem) ·
    //    POST KhoLuuTruGhi/tep-bat-dau (Xoá — gõ TOIUU) · tep-kiem-thu|tep-tam-dung|tep-tiep-tuc|tep-dung|tep-doi-chieu|tep-cai-dat (Cập nhật).
    public partial class CauHinhHeThongController
    {
        public const string MA_KHO_LUU_TRU = "cauhinhhethong_kholuutrucontroller";
        private static readonly Regex _kltLenh = new(@"^(tong-quan|theo-nam|quet-tep|cat-xem|goi|tien-do|lich-su|tep-trang-thai)$", RegexOptions.Compiled);
        private static readonly Regex _kltGhi = new(@"^(cat|xoa-goi|phuc-hoi|tai-len|tep-kiem-thu|tep-bat-dau|tep-tam-dung|tep-tiep-tuc|tep-dung|tep-doi-chieu|tep-cai-dat)$", RegexOptions.Compiled);

        /// <summary>Quyền từng thao tác kho lưu trữ (admin / CapNhat:TaiKhoanQuanTri: tất cả; đang «làm thay»: không).</summary>
        private (bool Xem, bool Xoa, bool CapNhat, bool ThongKe) QuyenKhoLuuTruTT()
        {
            var u = _contextAccessor.HttpContext?.User?.Identity?.Name?.Trim();
            if (string.IsNullOrEmpty(u) || !string.IsNullOrEmpty(Request.Cookies[FE.Helpers.Common.COOKIE_LAMTHAY])) return default;
            var cfg = HttpContext.RequestServices.GetService<IConfiguration>();
            var ds = cfg?.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (ds == null || ds.Count == 0) ds = new() { "admin" };
            if (ds.Any(x => x!.Equals(u, StringComparison.OrdinalIgnoreCase))) return (true, true, true, true);
            try { var p = GetPhanQuyen(MA_KHO_LUU_TRU); return p == null ? default : (p.IsXem, p.IsXoa, p.IsCapNhat, p.IsThongKe); } catch { return default; }
        }

        /// <summary>Quyền xem kho lưu trữ: tài khoản quản trị cập nhật (mặc định admin) hoặc quyền Xem chức năng; đang «làm thay» → không.</summary>
        private bool QuyenKhoLuuTru()
        {
            var u = _contextAccessor.HttpContext?.User?.Identity?.Name?.Trim();
            if (string.IsNullOrEmpty(u) || !string.IsNullOrEmpty(Request.Cookies[FE.Helpers.Common.COOKIE_LAMTHAY])) return false;
            var cfg = HttpContext.RequestServices.GetService<IConfiguration>();
            var ds = cfg?.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (ds == null || ds.Count == 0) ds = new() { "admin" };
            if (ds.Any(x => x!.Equals(u, StringComparison.OrdinalIgnoreCase))) return true;
            try { var p = GetPhanQuyen(MA_KHO_LUU_TRU); return p != null && p.IsXem; } catch { return false; }
        }

        [HttpGet]
        public IActionResult KhoLuuTru()
        {
            ViewBag.PHANQUYEN = GetPhanQuyen();
            ViewBag.QuyenKhoLuuTru = QuyenKhoLuuTru();
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cấu hình hệ thống", Url = "/CauHinhHeThong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Kho lưu trữ & Máy chủ", Url = "#", IsActive = true }
            };
            return View("~/Views/HeThong/CauHinhHeThong/KhoLuuTru.cshtml");
        }

        [HttpGet]
        [Route("CauHinhHeThong/KhoLuuTruApi/{lenh}")]
        public Task<IActionResult> KhoLuuTruApi(string lenh)
        {
            if (!_kltLenh.IsMatch(lenh ?? "")) return Task.FromResult<IActionResult>(BadRequest("Lệnh không hợp lệ."));
            if (!QuyenKhoLuuTru()) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền chức năng «Kho lưu trữ & Hiệu năng máy chủ» (nhóm Hệ thống)."));
            return LuongBE("system/kholuutru/" + lenh + Request.QueryString.Value, null, HttpContext.RequestAborted, true);
        }

        [HttpGet]
        [Route("CauHinhHeThong/KhoLuuTruApi/quyen")]
        public IActionResult KhoLuuTruQuyen()
        {
            var q = QuyenKhoLuuTruTT();
            return Json(new { IsSuccess = true, Data = new { q.Xem, q.Xoa, q.CapNhat, q.ThongKe } });
        }

        [HttpGet]
        [Route("CauHinhHeThong/KhoLuuTruTai")]
        public Task<IActionResult> KhoLuuTruTai(string ten)
        {
            if (!QuyenKhoLuuTruTT().ThongKe) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền Thống kê (tải gói) chức năng «Kho lưu trữ & Hiệu năng máy chủ»."));
            if (!Regex.IsMatch(ten ?? "", @"^Archive_[A-Za-z0-9_\-]+\.zip$")) return Task.FromResult<IActionResult>(BadRequest("Tên gói không hợp lệ."));
            return LuongBE("system/kholuutru/tai-goi?ten=" + Uri.EscapeDataString(ten!), ten, HttpContext.RequestAborted, true);
        }

        [HttpPost]
        [Route("CauHinhHeThong/KhoLuuTruGhi/{*lenh}")]
        [DisableRequestSizeLimit]
        [RequestFormLimits(MultipartBodyLengthLimit = long.MaxValue, ValueLengthLimit = int.MaxValue)]
        public Task<IActionResult> KhoLuuTruGhi()
        {
            // KHÔNG nhận tham số (như CapNhatApi): MVC sẽ đọc hết thân multipart trước khi chuyển tiếp
            var lenh = (RouteData.Values["lenh"]?.ToString() ?? "").Trim('/');
            if (!_kltGhi.IsMatch(lenh)) return Task.FromResult<IActionResult>(BadRequest("Lệnh không hợp lệ."));
            var q = QuyenKhoLuuTruTT();
            bool nguy = lenh is "cat" or "xoa-goi" or "tep-bat-dau";   // 16/12: «Bắt đầu tối ưu kho tệp» xoá tệp gốc sau khi nén → quyền Xoá; các lệnh tep-* khác = Cập nhật
            bool duoc = nguy ? q.Xoa : q.CapNhat;
            if (!duoc) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền " + (nguy ? "Xoá" : "Cập nhật") + " chức năng «Kho lưu trữ & Hiệu năng máy chủ» (nhóm Hệ thống)."));
            var than = new StreamContent(Request.Body, 1 << 16);
            than.Headers.TryAddWithoutValidation("Content-Type", string.IsNullOrEmpty(Request.ContentType) ? "application/json" : Request.ContentType);
            if (Request.ContentLength.HasValue) than.Headers.ContentLength = Request.ContentLength;
            return LuongBE("system/kholuutru/" + lenh, null, HttpContext.RequestAborted, true, than);
        }
    }
}
