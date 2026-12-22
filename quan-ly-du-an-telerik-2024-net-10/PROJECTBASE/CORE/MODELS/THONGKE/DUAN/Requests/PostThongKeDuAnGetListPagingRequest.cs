namespace MODELS.THONGKE.DUAN.Requests
{
    public class PostThongKeDuAnGetListPagingRequest : GetListPagingRequest
    {
        public Guid? GiaiDoanId { get; set; }
        public int? LoaiDuAn { get; set; }
    }
}
