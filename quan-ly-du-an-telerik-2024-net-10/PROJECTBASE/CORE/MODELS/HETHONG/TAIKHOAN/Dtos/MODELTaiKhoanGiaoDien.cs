using System;

namespace MODELS.HETHONG.TAIKHOAN.Dtos
{
    // 11/12/2026 — giao diện từng tài khoản (theme/phông/cỡ chữ/nền/mật độ) để quản trị xem ở TaiKhoan/Index.
    public class MODELTaiKhoanGiaoDien
    {
        public Guid TaiKhoanId { get; set; }
        public string UserName { get; set; }
        public string Theme { get; set; }
        public string PhongChu { get; set; }
        public string CoChu { get; set; }
        public string Nen { get; set; }
        public string MatDo { get; set; }
        public DateTime NgayCapNhat { get; set; }
    }

    public class MODELTaiKhoanGiaoDienLuu
    {
        public bool DaLuu { get; set; }
    }

    // 11/12/2026 — người quản lý (uỷ quyền, TAIKHOAN_NGUOIQUANLY) của mọi tài khoản: hiện avatar + số ngay trên nút 👤+ ở TaiKhoan/Index
    public class MODELTaiKhoanNguoiQuanLyNho
    {
        public System.Guid TaiKhoanId { get; set; }
        public System.Guid NguoiQuanLyId { get; set; }
        public string? UserName { get; set; }
        public string? HoTen { get; set; }
        public string? AnhDaiDien { get; set; }
    }
}
