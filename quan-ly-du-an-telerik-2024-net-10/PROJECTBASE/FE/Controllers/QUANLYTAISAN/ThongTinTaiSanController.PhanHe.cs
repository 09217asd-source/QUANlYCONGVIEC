using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYTAISAN
{
    // ===== PHÂN HỆ QUẢN LÝ TÀI SẢN — màn của controller khác đặt trong phân hệ (mẫu KeToanController.ManPhanHe) =====
    // View bọc Views/QuanLyTaiSan/ThongTinTaiSan/PhanHe/*.cshtml nạp NGUYÊN view gốc qua _Khung → dùng chung action + BE API sẵn có (KHÔNG thêm BE).
    // Ngữ cảnh ?sbph=taisan → quyền theo phân hệ Tài sản (Common._phanHe["taisan"]).
    public partial class ThongTinTaiSanController
    {
        private const string PH_TS = "taisan", TEN_TS = "Quản lý tài sản", V_TS = "~/Views/QuanLyTaiSan/ThongTinTaiSan/PhanHe/";

        [HttpGet] public IActionResult DangQuanLy() => ManPhanHeKhung(PH_TS, TEN_TS, V_TS + "DangQuanLy.cshtml");   // TaiSanDangQuanLy
        [HttpGet] public IActionResult CanXuLy() => ManPhanHeKhung(PH_TS, TEN_TS, V_TS + "CanXuLy.cshtml");         // TaiSanCanXuLy
        [HttpGet] public IActionResult QuanLyXe() => ManPhanHeKhung(PH_TS, TEN_TS, V_TS + "QuanLyXe.cshtml");
        [HttpGet] public IActionResult ChungLoai() => ManPhanHeKhung(PH_TS, TEN_TS, V_TS + "ChungLoai.cshtml");     // ChungLoaiTaiSan

        // Góc nhìn kế toán của cùng dữ liệu tài sản: dùng lại NGUYÊN view bọc của phân hệ Kế toán (không sửa file Kế toán)
        [HttpGet] public IActionResult TaiSanKeToan() { ViewBag.Admin = FE.Helpers.Common.LaToanQuyen(GetUserName()); return ManPhanHeKhung(PH_TS, TEN_TS, "~/Views/KeToan/PhanHe/TaiSan.cshtml"); }
        [HttpGet] public IActionResult KhauHao() => ChanTrangCon("thongtintaisan_khauhaocontroller") ?? ManPhanHeKhung(PH_TS, TEN_TS, V_TS + "KhauHao.cshtml");         // KeToan/TaiSanKhauHao
    }
}
