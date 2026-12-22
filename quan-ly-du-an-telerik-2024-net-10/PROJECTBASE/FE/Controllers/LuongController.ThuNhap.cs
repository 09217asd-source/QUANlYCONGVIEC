using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 13/12/2026 — chủ dự án «trong nhóm Quản lý nhân sự thêm chức năng Thu nhập» (hình 1 cá nhân · hình 2 trưởng phòng / tài chính · hình 3 Ban Giám đốc).
    // KHÔNG màn mới: dùng lại màn «Chấm công – Thu nhập» (11/12, Views/Luong/ChamCongThuNhap.cshtml + sb-cc-thunhap.js) — một chức năng một màn gốc.
    // Lối vào riêng của chức năng SYS_MENU «luong_thunhapcontroller» (cấp sẵn vai trò nền «Cá nhân (tối giản)» = mọi người, admin bật / tắt ở /VaiTro):
    // khác «luong_tongthunhapcontroller» (thuộc danh sách màn lương — ai có Xem là đọc mọi số lương), dòng này chỉ mở màn; số liệu BE lọc theo token
    // (cá nhân = của mình; Xem theo phòng / Toàn công ty theo 2 chức năng luong_thunhap_phong / luong_thunhap_toancongty — BE/Helper/ThuNhapPhamVi.cs).
    // SQL: DOCUMENTS/NhanSu/Luong/thunhap_theo_vaitro_sysmenu_13-12.sql. CSDL chưa có dòng → không chặn (ChanTheoDong).
    public partial class LuongController
    {
        [HttpGet]
        public IActionResult ThuNhap()
        {
            var chan = ChanTheoDong("luong_thunhapcontroller");
            if (chan != null) return chan;
            if (string.IsNullOrWhiteSpace(Request.Query["sbph"]))
                return Redirect(Request.PathBase + Request.Path + Request.QueryString.Add("sbph", "luong"));
            ViewBag.CctnTk = GetUserId();
            ViewData["Title"] = "Thu nhập";
            return View("~/Views/Luong/ChamCongThuNhap.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
    }
}
