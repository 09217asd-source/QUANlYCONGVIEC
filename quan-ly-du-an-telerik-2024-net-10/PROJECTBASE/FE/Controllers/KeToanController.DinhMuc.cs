using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    /// <summary>
    /// 12/12/2026 — «Định mức chi phí dự án» trong chức năng Kế toán (chủ dự án: «Loại dự án đưa vào trong chức năng kế toán luôn»).
    /// Bộ chuẩn: loại dự án (thêm / đổi tên / ngừng) + % chi phí + dự phòng thuế + nhóm công việc mặc định; dữ liệu qua /ChiPhiDuAn/LaiLoApi/dinhmuc-*.
    /// Quyền: dòng SYS_MENU 'ketoan_dinhmucchiphicontroller' (admin bật / tắt; Sửa = sửa định mức, BE kiểm thật).
    /// </summary>
    public partial class KeToanController
    {
        public IActionResult DinhMucChiPhi()
        {
            var chan = ChanTheoDong("ketoan_dinhmucchiphicontroller"); if (chan != null) return chan;
            return View("~/Views/KeToan/DinhMucChiPhi.cshtml");
        }
    }
}
