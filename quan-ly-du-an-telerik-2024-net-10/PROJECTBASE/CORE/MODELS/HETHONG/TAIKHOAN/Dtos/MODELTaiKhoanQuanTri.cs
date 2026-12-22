using System;

namespace MODELS.HETHONG.TAIKHOAN.Dtos
{
    // ===== Quản trị tài khoản trong TaiKhoan/Index (08/12/2026) =====

    /// <summary>Mật khẩu tạm (chỉ trả khi người dùng CHƯA đổi — IsFirstLogin=1).</summary>
    public class MODELMatKhauTam
    {
        public string MatKhauTam { get; set; }
        public DateTime? NgayCap { get; set; }
        public string NguoiCap { get; set; }
        public bool ConHieuLuc { get; set; }
    }

    /// <summary>Kết quả khoá / mở khoá 1 tài khoản.</summary>
    public class MODELKhoaMo
    {
        public Guid Id { get; set; }
        public bool IsActived { get; set; }
    }

    /// <summary>1 dòng tài khoản bị / sẽ bị khoá do nhân sự nghỉ.</summary>
    public class MODELKhoaNghi
    {
        public string Id { get; set; }
        public string NhanSuId { get; set; }
        public string UserName { get; set; }
        public string HoTen { get; set; }
        public string MaNhanSu { get; set; }
        public bool DaKhoa { get; set; }
    }

    /// <summary>Kết quả reset mật khẩu (trả về FE để hiện 1 lần).</summary>
    public class MODELResetMatKhau
    {
        public Guid Id { get; set; }
        public string MatKhauMoi { get; set; }
    }

    /// <summary>1 hồ sơ nhân sự cùng tên — gợi ý để gắn lại NhanSuId.</summary>
    public class MODELNSGoiY
    {
        public string NhanSuId { get; set; }
        public string MaNhanSu { get; set; }
        public string HoTen { get; set; }
        public string CCCD { get; set; }
        public string SoDienThoai { get; set; }
        public string PhongBan { get; set; }
        public bool DangGan { get; set; }
        public int SoTkDangGan { get; set; }
    }

    /// <summary>1 dòng cảnh báo trùng / thiếu / lệch thông tin.</summary>
    public class MODELRaSoatTrung
    {
        public string Loai { get; set; }      // USERNAME|EMAIL|SDT|CCCD|MANV|LECH|THIEU|NGHI
        public string MucDo { get; set; }     // CAO|TB|THAP
        public string NhomKhoa { get; set; }
        public int SoLuong { get; set; }
        public string DanhSach { get; set; }
        public string GoiY { get; set; }
    }
}
