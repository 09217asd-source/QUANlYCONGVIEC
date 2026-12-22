namespace MODELS.THONGKE.THONGKEVIEC.Dtos
{
    public class MODELSoGioCongQuaHanSoVoiPhongBan
    {
        public Guid Id { get; set; }
        public string? NguoiThucHien { get; set; }
        public string? DuAn { get; set; }
        public string? TenCongViec { get; set; }
        public double GioCongDuKien { get; set; }
        public double SoGioThucTe { get; set; }
        public double QuaHan { get; set; }
    }
}
