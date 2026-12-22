namespace MODELS.THONGKE.THONGKECONGVIECOT.Dtos
{
    public class MODELThongKeCongViecOT
    {
        public Guid Id { get; set; }
        public string? TenCongViec { get; set; }
        public string? TenCongViecCon { get; set; }
        public double? SoGioCong { get; set; }
        public string? NgayHoanThanhStr { get; set; }
        public DateTime? NgayHoanThanh { get; set; }
        public string? LyDoOT { get; set; }
        public Guid? NhanSuId { get; set; }
        public string? HoTenNhanSu { get; set; }
        public Guid? PhongBanId { get; set; }
        public string? TenPhongBan { get; set; }
        public Guid? DonViId { get; set; }
        public string? TenDonVi { get; set; }
        public Guid? DuAnId { get; set; }
        public string? TenDuAn { get; set; }
        public string? SoGioStr { get; set; }
        public int? STT { get; set; }
    }
}
