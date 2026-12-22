using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSU
{
    // [02/12/2026] Quản lý nhân sự › Người duyệt lương: danh sách người được ủy quyền duyệt bảng lương / mở khoá lương (ceo luôn có quyền),
    // email nhận thư. Dữ liệu qua /Luong/TncnApi/ld-ds · ld (sp_HR_LUONG_TrinhDuyet) — DOCUMENTS/NhanSu/Luong/luong_trinhduyet_02-12.sql
    public class NguoiDuyetLuongController : BaseController<NguoiDuyetLuongController>
    {
        public IActionResult Index() => Redirect("/ThongTinNhanSu/Index?tab=nguoiduyet");   // [02/12/2026] đã thành tab (chỉ ceo) trong Thông tin nhân sự
    }
}
