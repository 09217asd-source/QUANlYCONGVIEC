namespace MODELS.BASE
{
    public class MODELCombobox
    {
        public string? Text { get; set; } = string.Empty;
        public string? Value { get; set; } = string.Empty;
        public int? Sort { get; set; }
        public string? Parent { get; set; }
        public bool IsSelected { get; set; } = false;
        public Guid? GiaiDoanId { get; set; }
        public int? Tong { get; set; } = 0;
        public double? SoGioCong { get; set; }

        public double? DonGiaBan { get; set; }
        public int? GiaVon { get; set; }
        public DateTime? NgayNhap { get; set; }
        public string? Ma { get; set; }
        public int? TongSo { get; set; } = 0;
        public int? TrangThaiId { get; set; } = 0;
    }
    public class MODELThongKeTrangThai
    {
        public int? TatCa { get; set; } = 0;
        public int? DangLapHoSo { get; set; } = 0;
        public int? DangThucHien { get; set; } = 0;
        public int? BaoHanh { get; set; } = 0;
        public int? DuyTri { get; set; } = 0;
        public int? QuaHan { get; set; } = 0;
        public int? KetThuc { get; set; } = 0;
        public int? ChuaXacDinh { get; set; } = 0;
    }
    public class MODELMessage
    {
        public string? Message { get; set; } = "";
        public string? PhongBan { get; set; } = "";
        public string? TaiKhoan { get; set; } = "";


    }
    public class BirthdayItemDto : MODELCombobox
    {
        public string? Avatar { get; set; }
        public string? BirthText { get; set; }   // dd/MM
        public bool IsToday { get; set; }
        public DateTime? BirthDate { get; set; }
    }

}
