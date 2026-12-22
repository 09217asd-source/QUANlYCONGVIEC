namespace MODELS.DANHMUC.LOAIHOPDONG.Dtos
{
    public class MODELLoaiHopDong : MODELBase
    {
        public Guid Id { get; set; }

        public string Ma { get; set; } = null!;

        public string TenGoi { get; set; } = null!;
    }
}
