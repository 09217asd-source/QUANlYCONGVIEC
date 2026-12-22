namespace MODELS.HETHONG.TAIKHOAN.Dtos
{
    public class MODELNhatKy
    {
        public long Id { get; set; }
        public DateTime Date { get; set; }
        public string Thread { get; set; } = null!;
        public string Level { get; set; } = null!;
        public string Logger { get; set; } = null!;
        public string Message { get; set; } = null!;
        public string? Exception { get; set; }
        public string UserName { get; set; }
        public Guid DonViId { get; set; }
        public string DonVi { get; set; }
        public string IpAddress { get; set; }
        public string Loai { get; set; }

        // Bổ sung ở service theo tài khoản (stored procedure không trả về)
        public string? HoTen { get; set; }
        public Guid? PhongBanId { get; set; }
        public string? PhongBan { get; set; }
        /// <summary>Khoá nhánh trên cây: Id đơn vị, hoặc một trong các nhóm riêng của MODELNhatKyNut</summary>
        public string? KhoaDonVi { get; set; }
        public string? KhoaPhongBan { get; set; }
        /// <summary>Username dùng để lọc theo cây; dòng không có người dùng thì là MODELNhatKyNut.KHONG_RO</summary>
        public string? KhoaNguoiDung { get; set; }
        public string? ChucNang { get; set; }
    }

    /// <summary>Cây + số liệu thống kê của một bảng nhật ký</summary>
    public class MODELThongKeNhatKy
    {
        /// <summary>Theo bộ lọc, KHÔNG tính lựa chọn trên cây</summary>
        public List<MODELNhatKyNut> Cay { get; set; } = new List<MODELNhatKyNut>();
        /// <summary>Số dòng máy chủ báo theo bộ lọc; lớn hơn SoDongDaDoc khi vượt giới hạn đọc</summary>
        public int TongDong { get; set; }
        public int SoDongDaDoc { get; set; }
        public bool BiGioiHan { get; set; }

        // Các số dưới đây theo bộ lọc VÀ lựa chọn trên cây
        public int TongLuot { get; set; }
        public int SoNguoiDung { get; set; }
        public int SoTaiKhoan { get; set; }
        public int SoLoi { get; set; }
        public int SoIp { get; set; }
        /// <summary>null: khoảng ngày đang lọc không chứa hôm nay</summary>
        public int? HomNay { get; set; }
        /// <summary>null: khoảng ngày đang lọc không chứa đủ 7 ngày gần nhất</summary>
        public int? BayNgay { get; set; }
        public int SoNgay { get; set; }
        public DateTime? LanCuoi { get; set; }
        /// <summary>ngay | tuan | thang</summary>
        public string KieuNhom { get; set; } = "ngay";
        public List<MODELNhatKyTheoNgay> TheoNgay { get; set; } = new List<MODELNhatKyTheoNgay>();
        public List<MODELNhatKyXepHang> TopNguoiDung { get; set; } = new List<MODELNhatKyXepHang>();
        public List<MODELNhatKyXepHang> TopChucNang { get; set; } = new List<MODELNhatKyXepHang>();
        public List<MODELNhatKyXepHang> TopIp { get; set; } = new List<MODELNhatKyXepHang>();
    }

    /// <summary>Một người dùng trên cây, kèm đơn vị / phòng ban hiện tại của tài khoản</summary>
    public class MODELNhatKyNut
    {
        public const string CHUA_CO = "chua-co";
        public const string KHONG_TAI_KHOAN = "khong-tai-khoan";
        public const string KHONG_RO = "(khong-ro)";

        public string KhoaDonVi { get; set; } = "";
        public string DonVi { get; set; } = "";
        public string KhoaPhongBan { get; set; } = "";
        public string PhongBan { get; set; } = "";
        public string KhoaNguoiDung { get; set; } = "";
        public string UserName { get; set; } = "";
        public string HoTen { get; set; } = "";
        /// <summary>Rỗng, "Đã khoá" hoặc "Đã xoá"</summary>
        public string TrangThai { get; set; } = "";
        public int SoLuot { get; set; }
        public int SoLoi { get; set; }
        public DateTime? LanCuoi { get; set; }
    }

    public class MODELNhatKyTheoNgay
    {
        public DateTime Ngay { get; set; }
        public string Nhan { get; set; } = "";
        public int SoLuot { get; set; }
        public int SoLoi { get; set; }
        public int SoNguoi { get; set; }
    }

    public class MODELNhatKyXepHang
    {
        public string Khoa { get; set; } = "";
        public string Ten { get; set; } = "";
        public string GhiChu { get; set; } = "";
        public int SoLuot { get; set; }
        public int SoLoi { get; set; }
    }

}
