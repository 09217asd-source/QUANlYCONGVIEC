using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // ===== TỔNG HỢP THEO MẪU LƯƠNG CÔNG TY (01/12/2026) =====
    // Tab "Tổng hợp mẫu": (1) bảng lương gộp đúng cột sheet "MERGE LUONG T01"; (2) chi phí nhân sự theo phòng (sheet "tong NS theo phong").
    // Dữ liệu qua cổng JSON của Lương: /Luong/TncnApi/bl-tonghop, bl-chiphi → SP sp_HR_BANGLUONG_TongHop, sp_HR_CHIPHI_NhanSuTheoPhong
    // (DOCUMENTS/NhanSu/Luong/bangluong_tonghop_chiphi.sql). Đối chiếu mẫu: DOCUMENTS/NhanSu/Luong/DoiChieu_MauLuong_HeThong.md.
    public partial class LuongController
    {
        [HttpGet]
        public IActionResult TongHopMau() => View("~/Views/QuanLyNhanSu/Payroll/TongHopMau.cshtml", QuyenDuLieuLuong() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
    }
}
