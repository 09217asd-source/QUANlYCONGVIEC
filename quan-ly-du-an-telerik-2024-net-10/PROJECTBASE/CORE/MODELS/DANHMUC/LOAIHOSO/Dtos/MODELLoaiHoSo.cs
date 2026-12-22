namespace MODELS.DANHMUC.LOAIHOSO.Dtos
{
    public class MODELLoaiHoSo : MODELBase
    {
        public Guid Id { get; set; }

        public string MaLoaiHoSo { get; set; } = null!;

        public string TenGoi { get; set; } = null!;
    }
}
