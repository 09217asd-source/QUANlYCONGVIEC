using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSU
{
    // Bước 2 (08/12/2026): TRANG QUY CHẾ CÔNG KHAI — cách tính Giờ công hiệu suất / KPI / chia thưởng 2 bể.
    // Trang chỉ đọc cho mọi nhân viên; số liệu bind động từ api/diemthang/quy-che (thang điểm hiện hành). Không thêm controller mới (partial).
    public partial class ThongTinNhanSuController
    {
        public IActionResult QuyCheKPI() => View("~/Views/QuanLyNhanSu/DiemDanhGia/QuyCheKPI.cshtml");
    }
}
