using System;

namespace MODELS.HETHONG.TAIKHOAN.Requests
{
    // Tham số cho các thao tác quản trị trong TaiKhoan/Index (08/12/2026).
    public class QuanTriTaiKhoanRequest
    {
        public Guid Id { get; set; }            // tài khoản
        public string HanhDong { get; set; }    // KHOA | MOKHOA
        public string LyDo { get; set; }
        public bool ChayThat { get; set; }      // khoá theo nhân sự nghỉ: true = khoá thật
        public Guid NhanSuId { get; set; }      // gắn lại hồ sơ nhân sự (cùng tên)
    }
}
