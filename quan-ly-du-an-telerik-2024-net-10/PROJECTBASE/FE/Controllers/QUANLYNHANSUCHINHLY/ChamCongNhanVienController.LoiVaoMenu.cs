using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 07/12/2026 — lối vào từ menu «Chấm công – Sản lượng dự án» (xem ChamCongNhanSuDuAnController.LoiVaoMenu.cs). Chỉ chuyển hướng.
    public partial class ChamCongNhanVienController
    {
        // 08/12: «Chấm công nhanh · QR» ĐÃ GỘP vào màn «Chấm công sản lượng» (tab Điểm danh · QR) — lối vào về thẳng bước 2, mở tab QR
        public IActionResult MenuChamNhanh() => Redirect("/ChamCongNhanSuDuAn/Index?cctab=qr");

        // «Dự án của tôi» — mở thẳng màn SBDaCuaToi bằng deep link ?dact=1 (sb-duan-cuatoi.js nạp ở _Layout, tự mở; không nhảy về trang chủ)
        public IActionResult MenuDuAnCuaToi() => Redirect("/ChamCongNhanSuDuAn/Index?cctab=nhung&nh=dact");   // 09/12: gộp thành tab «Dự án của tôi» của màn Chấm công sản lượng (link ?dact=1 cũ vẫn mở)
    }
}
