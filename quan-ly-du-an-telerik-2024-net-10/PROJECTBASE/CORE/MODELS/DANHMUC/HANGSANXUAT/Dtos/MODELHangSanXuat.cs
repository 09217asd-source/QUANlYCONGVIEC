namespace MODELS.DANHMUC.HANGSANXUAT.Dtos
{
    public class MODELHangSanXuat : MODELBase
    {
        public Guid Id { get; set; }

        public string? Ma { get; set; }

        public string TenGoi { get; set; } = null!;
    }
}
