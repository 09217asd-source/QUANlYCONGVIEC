namespace MODELS.HETHONG.TAIKHOAN.Requests
{
    public class GetListPagingTaiKhoanRequest : GetListPagingRequest
    {
        public Guid? PhongBanId { get; set; }
        public Guid? Id { get; set; }
        public string? TrangThai { get; set; } = String.Empty;
        public Guid? DonViId { get; set; }
    }
}
