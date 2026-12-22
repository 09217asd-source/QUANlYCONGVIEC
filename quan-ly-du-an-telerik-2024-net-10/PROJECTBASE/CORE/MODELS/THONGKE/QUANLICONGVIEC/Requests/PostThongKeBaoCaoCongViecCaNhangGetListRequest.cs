namespace MODELS.THONGKE.QUANLICONGVIEC.Requests
{
    public class PostThongKeBaoCaoCongViecCaNhangGetListRequest
    {
        public Guid? TaiKhoanDangNhapId { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public string? UserName { get; set; }
        public bool IsHoanThanh { get; set; } = false;
    }
    public class PostThongKeCongViecCaNhanRequest
    {
        public Guid? TaiKhoanDangNhapId { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public string? UserName { get; set; }

    }
}
