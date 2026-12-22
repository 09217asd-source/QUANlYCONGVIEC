using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.NGHIEPVU
{
    // 04/12/2026 — «Việc theo hạn» (hình Hiday «Quản lý việc › Phòng quản lý / Việc cá nhân»): số việc đang thực hiện so với phòng / các phòng,
    // việc gom theo dự án, đến hạn trước lên trước, mở chi tiết → Xử lý. Cùng quyền với màn Xử lý công việc (mọi người đã đăng nhập).
    // Dữ liệu: /ThongKeBaoCaoCongViecCaNhan/BcMauApi/theo-han (SP chỉ đọc sp_QCV_TheoHan). JS dùng chung SBBaoCao.theoHan (sb-baocao-mau.js).
    public partial class XuLyCongViecController
    {
        [HttpGet]
        public IActionResult TheoHan(string phamVi)
        {
            GetPhanQuyen();
            ViewBag.PhamVi = string.Equals(phamVi, "phong", System.StringComparison.OrdinalIgnoreCase) ? "PHONG" : "TOI";
            return View("~/Views/NghiepVu/XuLyCongViec/TheoHan.cshtml");
        }
    }
}
