using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DANHMUC
{
    // 16/12/2026 — «Đầu việc theo nhóm» /CongViec/TheoNhom: cùng danh mục Công việc (DM_CONGVIEC) + nhóm sẵn có (DM_LOAIDUAN_CONGVIEC), chỉ trình bày lại theo nhóm
    // và tạo đầu việc gắn nhóm ngay. Không API mới: TaoNhanhApi + /ChiPhiDuAn … dinhmuc-mau-cv / dinhmuc-cv-loai-luu.
    public partial class CongViecController
    {
        public IActionResult TheoNhom() => ChanTrangCon("congviec_theonhomcontroller") ?? View("~/Views/DanhMuc/CongViec/TheoNhom.cshtml", GetPhanQuyen());
    }
}
