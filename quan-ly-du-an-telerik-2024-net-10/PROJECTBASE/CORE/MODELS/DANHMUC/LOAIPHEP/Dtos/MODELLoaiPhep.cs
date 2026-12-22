namespace MODELS.DANHMUC.LOAIPHEP.Dtos
{
    public class MODELLoaiPhep : MODELBase
    {
        public Guid Id { get; set; }

        public string TenGoi { get; set; } = null!;

        public int ThoiGianNghiToiDa1Nam { get; set; }

        public string? GhiChu { get; set; }
    }
}
