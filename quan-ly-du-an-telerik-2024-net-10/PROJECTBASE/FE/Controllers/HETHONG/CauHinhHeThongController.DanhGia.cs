using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QuanLyHeThong
{
    // 12/12/2026 — ĐÁNH GIÁ & GÓP Ý CHỨC NĂNG (màn quản lý; không tạo controller FE mới: partial của Cấu hình hệ thống).
    // Quyền: chức năng SYS_MENU «cauhinhhethong_danhgiachucnangcontroller» (Quản trị hệ thống › 05. Nhật ký – Bảo mật) — mặc định chỉ admin;
    // Xem = danh sách + thống kê, Sửa = đổi trạng thái + trả lời. Dữ liệu qua /Home/DgApi (BE-SP kiểm lại). SQL: DOCUMENTS/HeThong/danhgia_chucnang_12-12.sql.
    public partial class CauHinhHeThongController
    {
        public const string MA_DANH_GIA = "cauhinhhethong_danhgiachucnangcontroller";

        [HttpGet]
        public IActionResult DanhGiaChucNang()
        {
            var chan = ChanTrangCon(MA_DANH_GIA);
            if (chan != null) return chan;
            var q = GetPhanQuyen(MA_DANH_GIA) ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            ViewBag.PHANQUYEN = q;
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản trị hệ thống", Url = "#" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Đánh giá & góp ý chức năng", Url = "#", IsActive = true }
            };
            return View("~/Views/HeThong/CauHinhHeThong/DanhGiaChucNang.cshtml", q);
        }
    }
}
