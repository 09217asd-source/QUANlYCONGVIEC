namespace MODELS.DANHMUC.HANGHOA.Requests
{
    public class PostHangHoaGetAllRequests : GetAllRequest
    {
        public Guid? HangHoaId { get; set; }
        public int? SoLuong { get; set; }
        public Guid? BanHangId { get; set; }
        public bool BanHang { get; set; } = false;
    }
}
