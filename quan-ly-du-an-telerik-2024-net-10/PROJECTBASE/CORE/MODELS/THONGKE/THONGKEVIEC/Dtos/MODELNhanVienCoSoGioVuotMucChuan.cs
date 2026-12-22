namespace MODELS.THONGKE.THONGKEVIEC.Dtos
{
    public class MODELNhanVienCoSoGioVuotMucChuan
    {
        public string UserName { get; set; } = string.Empty;
        public string HoTen { get; set; } = string.Empty;
        public string TenPhongBan { get; set; } = string.Empty;
        public double SoGioCong { get; set; }
        public double SoGioOT { get; set; }
        public double SoGioCongOTWeekend { get; set; }
        public double SoGioTieuChuan { get; set; }
        public double TongCong
        {
            get
            {
                return SoGioCong + SoGioOT + SoGioCongOTWeekend;
            }
        }
    }
}
