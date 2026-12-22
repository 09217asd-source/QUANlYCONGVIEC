namespace MODELS.DANHMUC.LOAICHIPHI.Dtos
{
    public class MODELLoaiChiPhi : MODELBase
    {
        public Guid Id { get; set; }

        public string MaChiPhi { get; set; } = null!;

        public string TenGoi { get; set; } = null!;

        public string DonViTinh { get; set; } = null!;

        public double DonGia { get; set; }

        public string? GhiChu { get; set; }
    }
}
