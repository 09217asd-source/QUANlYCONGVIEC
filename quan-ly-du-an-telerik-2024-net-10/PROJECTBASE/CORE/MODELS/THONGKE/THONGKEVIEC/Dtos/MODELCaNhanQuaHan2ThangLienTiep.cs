namespace MODELS.THONGKE.THONGKEVIEC.Dtos
{
    public class MODELCaNhanQuaHan2ThangLienTiep
    {
        public Guid Id { get; set; }
        public string NguoiThucHien { get; set; } = string.Empty;
        public string DuAn { get; set; } = string.Empty;
        public string TenCongViec { get; set; } = string.Empty;
        public double GioCongDuKien { get; set; }
        public double SoGioThucTe { get; set; }
        public string PhongBan { get; set; } = string.Empty;
        public DateTime DuKienDenNgay { get; set; }
    }
}
