namespace MODELS.THONGKE.THONGKEVIEC.Dtos
{
    public class MODELSoGioCongDuAnSoVoiCongTy
    {
        public Guid Id { get; set; }
        public string MaDuAn { get; set; }
        public string TenDuAn { get; set; }
        public string? UserName { get; set; }
        public string? HoTen { get; set; }
        public double TongGioCong { get; set; }
        public double TyLe { get; set; }
    }
}
