using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 12/12/2026 — «Rà soát quyền theo quý» (access review như công ty lớn): /Home/RaSoatQuyen.
    // Mọi người đăng nhập mở được (người quản lý xác nhận quyền của người mình quản lý — không cần quyền /VaiTro);
    // dữ liệu + ai được làm gì do dbo.sp_HT_RaSoatQuyen kiểm (gọi qua /ChamCongNhanVien/ChamNhanhApi/rsq-*). SQL: DOCUMENTS/HeThong/rasoat_quyen_quy_12-12.sql
    public partial class HomeController
    {
        public IActionResult RaSoatQuyen() => View("~/Views/Home/RaSoatQuyen.cshtml");
    }
}
