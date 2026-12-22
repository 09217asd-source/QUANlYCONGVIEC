namespace MODELS.DANHMUC.LOAICONGVIEC.Dtos
{
    public class MODELLoaiCongViec : MODELBase
    {
        public Guid Id { get; set; }

        public string Ma { get; set; } = null!;

        public string TenGoi { get; set; } = null!;
    }
}
