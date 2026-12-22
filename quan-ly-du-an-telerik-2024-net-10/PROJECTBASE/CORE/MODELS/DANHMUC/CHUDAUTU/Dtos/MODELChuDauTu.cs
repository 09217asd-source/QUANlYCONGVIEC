namespace MODELS.DANHMUC.CHUDAUTU.Dtos
{
    public class MODELChuDauTu : MODELBase
    {
        public Guid Id { get; set; }

        public string MaToChuc { get; set; } = null!;

        public string TenToChuc { get; set; } = null!;

        public string? MaSoThue { get; set; }

        public string? DiaChi { get; set; }

        public string? Email { get; set; }

        public string? SoTaiKhoan { get; set; }

        public Guid? NganHangId { get; set; }

        public string? NguoiLienHe { get; set; }

        public string? SoLienHe { get; set; }

        public Guid? TinhThanhId { get; set; }
    }
}
