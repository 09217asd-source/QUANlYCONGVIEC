namespace MODELS.DANHMUC.LOAIHOPDONGLAODONG.Dtos
{
    public class MODELLoaiHopDongLaoDong : MODELBase
    {
        public Guid Id { get; set; }

        public string Ma { get; set; } = null!;

        public string TenGoi { get; set; } = null!;

        public string? GhiChu { get; set; }
    }
}
