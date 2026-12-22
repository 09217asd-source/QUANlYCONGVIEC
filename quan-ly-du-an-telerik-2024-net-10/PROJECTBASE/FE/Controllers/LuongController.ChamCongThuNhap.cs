using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 11/12/2026 khuya — chủ dự án «trang Chấm công thu nhập: hãy tạo thành view khác» + «Làm thành chức năng riêng, độc lập» + «tránh nhúng tùm lum».
    // Màn gốc của mục menu «Chấm công – Thu nhập» (Quản lý Nhân sự): thẻ số tháng + ô mở từng chức năng (mở trang riêng, KHÔNG iframe / nhúng).
    // Quyền: dùng chung phân hệ Lương (?sbph=luong) như TongThuNhap — không quyền mới. Số liệu: /Luong/TncnApi/tong-thu-nhap (sẵn có, chỉ đọc);
    // không có quyền xem tổng hợp thì ẩn khối số, ô chức năng vẫn hiện theo quyền (sbAnKhongQuyen).
    public partial class LuongController
    {
        [HttpGet]
        public IActionResult ChamCongThuNhap()
        {
            if (string.IsNullOrWhiteSpace(Request.Query["sbph"]))
                return Redirect(Request.PathBase + Request.Path + Request.QueryString.Add("sbph", "luong"));
            ViewBag.CctnTk = GetUserId();   // tab «Nhập giờ công OT»: OT của chính mình (BE chỉ cho đọc TkId = người đăng nhập)
            return View("~/Views/Luong/ChamCongThuNhap.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
    }
}
