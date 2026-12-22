namespace MODELS.DANHMUC.CHUCVU.Dtos
{
    public class MODELChucVu : MODELBase
    {
        public Guid Id { get; set; }

        public string MaChucVu { get; set; } = null!;

        public string TenChucVu { get; set; } = null!;
        public string TenVTVL { get; set; } = null!;
        public int CapDo { get; set; } = 1;
        public bool? IsLeader { get; set; } = false;
        public Guid? ThangBangLuongVTVLId { get; set; } = Guid.Empty;
    }
}
