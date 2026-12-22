using Microsoft.AspNetCore.Mvc;
using System.Text.RegularExpressions;

namespace FE.Controllers.QuanLyHeThong
{
    // 15/12/2026 — «SỬ DỤNG THEO ĐƠN VỊ» ĐỢT 1 (đo + xem, chưa tính phí) — thiết kế DOCUMENTS/HeThong/ThietKe_DoLuong_SuDung_DonVi_ThuPhi_15-12.md.
    // Partial của Cấu hình hệ thống (không controller FE mới). Quyền: SYS_MENU «cauhinhhethong_donvisudungcontroller» (Xem; Cập nhật = chốt lại số đo);
    // admin / CapNhat:TaiKhoanQuanTri mặc định; không khi «làm thay». BE kiểm lại (BE/Helper/LuuTru/DonViSuDungApi.cs).
    //  - GET  /CauHinhHeThong/DonViSuDung                  màn
    //  - GET  /CauHinhHeThong/DonViSuDungApi/{tong-quan|xu-huong|quyen}
    //  - POST /CauHinhHeThong/DonViSuDungTinh  {Ngay?}      chốt lại số đo ngày + tính bù
    //  - Đợt 2: POST /CauHinhHeThong/DonViSuDungHanMuc {DonViId, MaChiSo, HanMuc, Nguong, GhiChu} · GET DonViSuDungApi/hanmuc-ls
    //  - Đợt 3: GET/POST /CauHinhHeThong/DonViPhiApi/{goi|dangky|phi|phi-ls|phi/<lenh>} (gói + phí tháng; BE xét đúng quyền từng lệnh)
    //           GET /CauHinhHeThong/DonViCuaToi (+ DonViPhiApi/cuatoi) — «Sử dụng & phí của đơn vị» (cauhinhhethong_donvicuatoicontroller)
    public partial class CauHinhHeThongController
    {
        public const string MA_DONVI_SUDUNG = "cauhinhhethong_donvisudungcontroller";
        public const string MA_DONVI_PHI = "cauhinhhethong_donviphicontroller";
        public const string MA_DONVI_CUATOI = "cauhinhhethong_donvicuatoicontroller";
        private static readonly Regex _dvPhiGet = new(@"^(goi|phi|phi-ls|cuatoi)$", RegexOptions.Compiled);
        private static readonly Regex _dvPhiPost = new(@"^(goi|dangky|phi/(tinh|dieuchinh|trinh|tralai|duyet|mokhoa))$", RegexOptions.Compiled);

        // Đợt 3: quyền phí (Xem / Cập nhật = lập · điều chỉnh · trình / Duyệt = duyệt · trả lại · mở khoá) + màn «của đơn vị mình»
        private (bool Xem, bool CapNhat, bool Duyet, bool CuaToi) QuyenDonViPhi()
        {
            var u = _contextAccessor.HttpContext?.User?.Identity?.Name?.Trim();
            if (string.IsNullOrEmpty(u) || !string.IsNullOrEmpty(Request.Cookies[FE.Helpers.Common.COOKIE_LAMTHAY])) return default;
            if (QuyenDonViSuDung() is { CapNhat: true } && LaQuanTriDvsd(u)) return (true, true, true, true);
            try
            {
                var p = GetPhanQuyen(MA_DONVI_PHI); var c = GetPhanQuyen(MA_DONVI_CUATOI);
                return (p?.IsXem == true, p?.IsCapNhat == true, p?.IsDuyet == true, c?.IsXem == true);
            }
            catch { return default; }
        }

        private bool LaQuanTriDvsd(string u)
        {
            var cfg = HttpContext.RequestServices.GetService<IConfiguration>();
            var ds = cfg?.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (ds == null || ds.Count == 0) ds = new() { "admin" };
            return ds.Any(x => x!.Equals(u, StringComparison.OrdinalIgnoreCase));
        }
        private static readonly Regex _dvsdLenh = new(@"^(tong-quan|xu-huong|hanmuc-ls)$", RegexOptions.Compiled);

        private (bool Xem, bool CapNhat) QuyenDonViSuDung()
        {
            var u = _contextAccessor.HttpContext?.User?.Identity?.Name?.Trim();
            if (string.IsNullOrEmpty(u) || !string.IsNullOrEmpty(Request.Cookies[FE.Helpers.Common.COOKIE_LAMTHAY])) return default;
            var cfg = HttpContext.RequestServices.GetService<IConfiguration>();
            var ds = cfg?.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (ds == null || ds.Count == 0) ds = new() { "admin" };
            if (ds.Any(x => x!.Equals(u, StringComparison.OrdinalIgnoreCase))) return (true, true);
            try { var p = GetPhanQuyen(MA_DONVI_SUDUNG); return p == null ? default : (p.IsXem, p.IsCapNhat); } catch { return default; }
        }

        [HttpGet]
        public IActionResult DonViSuDung()
        {
            ViewBag.PHANQUYEN = GetPhanQuyen();
            ViewBag.QuyenDonViSuDung = QuyenDonViSuDung().Xem || QuyenDonViPhi().Xem;
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cấu hình hệ thống", Url = "/CauHinhHeThong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Sử dụng theo đơn vị", Url = "#", IsActive = true }
            };
            return View("~/Views/HeThong/CauHinhHeThong/DonViSuDung.cshtml");
        }

        [HttpGet]
        [Route("CauHinhHeThong/DonViSuDungApi/quyen")]
        public IActionResult DonViSuDungQuyen()
        {
            var q = QuyenDonViSuDung(); var f = QuyenDonViPhi();
            return Json(new { IsSuccess = true, Data = new { q.Xem, q.CapNhat, PhiXem = f.Xem, PhiCapNhat = f.CapNhat, PhiDuyet = f.Duyet } });
        }

        // Đợt 3: màn «Sử dụng & phí của đơn vị» (CEO đơn vị — chỉ đơn vị đang chọn, chỉ đọc)
        [HttpGet]
        public IActionResult DonViCuaToi()
        {
            ViewBag.PHANQUYEN = GetPhanQuyen();
            ViewBag.QuyenDonViCuaToi = QuyenDonViPhi().CuaToi;
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Sử dụng & phí của đơn vị", Url = "#", IsActive = true }
            };
            return View("~/Views/HeThong/CauHinhHeThong/DonViCuaToi.cshtml");
        }

        // Đợt 3: chuyển tiếp lệnh gói / phí / của đơn vị — FE chặn sớm người không có quyền nào, BE xét đúng quyền từng lệnh
        [HttpGet]
        [Route("CauHinhHeThong/DonViPhiApi/{lenh}")]
        public Task<IActionResult> DonViPhiApiDoc(string lenh)
        {
            if (!_dvPhiGet.IsMatch(lenh ?? "")) return Task.FromResult<IActionResult>(BadRequest("Lệnh không hợp lệ."));
            var f = QuyenDonViPhi();
            bool duoc = lenh == "cuatoi" ? f.CuaToi : lenh == "goi" ? QuyenDonViSuDung().Xem : f.Xem;
            if (!duoc) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền chức năng này (nhóm Hệ thống)."));
            return LuongBE("system/donvisudung/" + lenh + Request.QueryString.Value, null, HttpContext.RequestAborted, true);
        }

        [HttpPost]
        [Route("CauHinhHeThong/DonViPhiApi/{*lenh}")]
        public Task<IActionResult> DonViPhiApiGhi(string lenh)
        {
            if (!_dvPhiPost.IsMatch(lenh ?? "")) return Task.FromResult<IActionResult>(BadRequest("Lệnh không hợp lệ."));
            var f = QuyenDonViPhi();
            bool duoc = lenh is "goi" or "dangky" ? QuyenDonViSuDung().CapNhat
                      : lenh is "phi/tralai" or "phi/duyet" or "phi/mokhoa" ? f.Duyet : f.CapNhat;
            if (!duoc) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền thao tác này (nhóm Hệ thống)."));
            var than = new StreamContent(Request.Body, 1 << 12);
            than.Headers.TryAddWithoutValidation("Content-Type", "application/json");
            if (Request.ContentLength.HasValue) than.Headers.ContentLength = Request.ContentLength;
            return LuongBE("system/donvisudung/" + lenh, null, HttpContext.RequestAborted, true, than);
        }

        [HttpGet]
        [Route("CauHinhHeThong/DonViSuDungApi/{lenh}")]
        public Task<IActionResult> DonViSuDungApi(string lenh)
        {
            if (!_dvsdLenh.IsMatch(lenh ?? "")) return Task.FromResult<IActionResult>(BadRequest("Lệnh không hợp lệ."));
            if (!QuyenDonViSuDung().Xem) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền chức năng «Sử dụng theo đơn vị» (nhóm Hệ thống)."));
            return LuongBE("system/donvisudung/" + lenh + Request.QueryString.Value, null, HttpContext.RequestAborted, true);
        }

        [HttpPost]
        [Route("CauHinhHeThong/DonViSuDungTinh")]
        public Task<IActionResult> DonViSuDungTinh()
        {
            if (!QuyenDonViSuDung().CapNhat) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền Cập nhật (chốt số đo) chức năng «Sử dụng theo đơn vị»."));
            var than = new StreamContent(Request.Body, 1 << 12);
            than.Headers.TryAddWithoutValidation("Content-Type", "application/json");
            if (Request.ContentLength.HasValue) than.Headers.ContentLength = Request.ContentLength;
            return LuongBE("system/donvisudung/tinh", null, HttpContext.RequestAborted, true, than);
        }

        // Đợt 2: lưu hạn mức tháng (quyền Cập nhật) — BE lưu + gọi cảnh báo ngay
        [HttpPost]
        [Route("CauHinhHeThong/DonViSuDungHanMuc")]
        public Task<IActionResult> DonViSuDungHanMuc()
        {
            if (!QuyenDonViSuDung().CapNhat) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền Cập nhật (hạn mức) chức năng «Sử dụng theo đơn vị»."));
            var than = new StreamContent(Request.Body, 1 << 12);
            than.Headers.TryAddWithoutValidation("Content-Type", "application/json");
            if (Request.ContentLength.HasValue) than.Headers.ContentLength = Request.ContentLength;
            return LuongBE("system/donvisudung/hanmuc", null, HttpContext.RequestAborted, true, than);
        }
    }
}
