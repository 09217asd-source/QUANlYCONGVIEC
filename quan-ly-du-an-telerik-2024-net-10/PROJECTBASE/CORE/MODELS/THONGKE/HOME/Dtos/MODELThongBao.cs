namespace MODELS.THONGKE.HOME.Dtos
{
    public class MODELThongBao : MODELBase
    {
        public Guid Id { get; set; }
        public string NguoiGui { get; set; } = null!;
        public string TieuDe { get; set; } = null!;
        public string? NoiDung { get; set; }
        public DateTime ThoiGian { get; set; }
    }
}
