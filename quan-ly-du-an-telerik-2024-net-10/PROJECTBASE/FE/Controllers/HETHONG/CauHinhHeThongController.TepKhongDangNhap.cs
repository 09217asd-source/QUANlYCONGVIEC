using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QuanLyHeThong
{
    // 12/12/2026 — NHẬT KÝ TẢI TỆP /Files/… THIẾU ĐĂNG NHẬP (BE/Helper/TepSauDangNhap.cs, chế độ «GhiNhatKy»): xem trang nào còn mở thẳng
    // máy chủ tệp BE trước khi chuyển sang «Chan». Quyền dùng chung «Cập nhật & Phục hồi hệ thống» (Xem) — không tạo quyền mới; BE kiểm lại.
    //  - GET  /CauHinhHeThong/TepKhongDangNhap        màn xem (Views/HeThong/CauHinhHeThong/TepKhongDangNhap.cshtml)
    //  - POST /CauHinhHeThong/TepKhongDangNhapDoc     đọc một ngày (BE cauhinhhethong/tep-khong-dangnhap)
    public partial class CauHinhHeThongController
    {
        /// <summary>Xem nhật ký: admin (hoặc CapNhat:TaiKhoanQuanTri) hoặc có quyền Xem/Thêm/Cập nhật màn «Cập nhật &amp; Phục hồi hệ thống»
        /// (mã cauhinhhethong_capnhathethongcontroller — cùng luật QuyenCapNhat() ở CauHinhHeThongController.CapNhat.cs). Đang «làm thay» → không.</summary>
        private bool XemNhatKyTep()
        {
            var u = _contextAccessor.HttpContext?.User?.Identity?.Name?.Trim();
            if (string.IsNullOrEmpty(u) || !string.IsNullOrEmpty(Request.Cookies[FE.Helpers.Common.COOKIE_LAMTHAY])) return false;
            var cfg = HttpContext.RequestServices.GetService<IConfiguration>();
            var ds = cfg?.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (ds == null || ds.Count == 0) ds = new() { "admin" };
            if (ds.Any(x => x!.Equals(u, StringComparison.OrdinalIgnoreCase))) return true;
            try { var p = GetPhanQuyen("cauhinhhethong_capnhathethongcontroller"); return p != null && (p.IsXem || p.IsThem || p.IsCapNhat); } catch { return false; }
        }

        [HttpGet]
        public IActionResult TepKhongDangNhap()
        {
            ViewBag.PHANQUYEN = GetPhanQuyen();
            ViewBag.LaQuanTri = XemNhatKyTep();
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cập nhật & Phục hồi", Url = "/CauHinhHeThong/CapNhatHeThong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Tệp mở khi chưa đăng nhập", Url = "#", IsActive = true }
            };
            return View("~/Views/HeThong/CauHinhHeThong/TepKhongDangNhap.cshtml");
        }

        [HttpPost]
        public async Task<IActionResult> TepKhongDangNhapDoc(string? ngay)
        {
            if (!XemNhatKyTep()) return Json(new { Status = false, Message = "Chỉ quản trị hệ thống xem được nhật ký này." });
            try
            {
                var r = await PostAPIAsync("cauhinhhethong/tep-khong-dangnhap", new { Ngay = ngay });
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { Status = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)Newtonsoft.Json.Linq.JToken.Parse(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }
    }
}
