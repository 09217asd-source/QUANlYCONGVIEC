namespace MODELS.THONGKE.THONGKEVIEC.Dtos
{
    public class MODELThongKeCongViec
    {
        public int STT { get; set; }
        public string? UserName { get; set; }
        public string? HoTen { get; set; }
        public string? PhongBan { get; set; }
        public double TongGioCong { get; set; }
        public int TongCongViec { get; set; }
        public int? TongCongViecHoanThanh { get; set; }
        public int? TongCongViecChuaHoanThanh { get; set; }
        public int? TongDuAnThamGia { get; set; }


    }
}