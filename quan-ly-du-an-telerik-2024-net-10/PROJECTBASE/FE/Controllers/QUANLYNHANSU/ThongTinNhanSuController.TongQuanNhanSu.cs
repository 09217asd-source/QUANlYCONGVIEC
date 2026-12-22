using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSU
{
    // 06/12/2026 — «Tổng quan nhân sự» theo tháng: toàn công ty / một đơn vị (màn 1) và một phòng ban (màn 2, chọn phòng ở bộ lọc).
    // Quyền: dùng chung quyền Thông tin nhân sự (không tạo quyền mới). Dữ liệu: G3Api "ns-tongquan" → BE api/nhansu3/ns-tongquan → sp_HR_NhanSu_TongQuan (chỉ đọc).
    // Lối vào: cửa sổ phân hệ Nhân sự (sb-phanhe-ts-ns.js, nhóm Tổng quan), nút trên Dashboard nhân sự; trang có nút quay lại Dashboard + link sâu sang hồ sơ.
    // Tham số URL: thang=yyyy-MM, dv=<DonViId>, pb=<PhongBanId>, tab=<mã tab>.
    public partial class ThongTinNhanSuController
    {
        [HttpGet]
        public IActionResult TongQuanNhanSu()
        {
            ViewBag.BeFile = FE.Helpers.Common.TepTrinhDuyet(Request);   // 12/12/2026: tệp qua FE (sau đăng nhập)
            return View("~/Views/QuanLyNhanSu/ThongTinNhanSu/TongQuanNhanSu.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
    }
}
