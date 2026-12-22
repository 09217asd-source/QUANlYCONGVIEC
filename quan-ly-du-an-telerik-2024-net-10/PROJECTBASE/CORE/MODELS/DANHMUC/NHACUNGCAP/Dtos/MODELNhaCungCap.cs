namespace MODELS.DANHMUC.NHACUNGCAP.Dtos
{
    public class MODELNhaCungCap : MODELBase
    {
        public Guid Id { get; set; }

        public string Ma { get; set; } = null!;

        public string? TenGoi { get; set; }

        public string? ViTri { get; set; }

        public string? SoDienThoai { get; set; }

        public string? TenNguoiLienHe { get; set; }

        public string? Web { get; set; }

        public string? DiaChi { get; set; }

        public string? GhiChu { get; set; }

        public string? MaSoThue { get; set; }
    }
}
