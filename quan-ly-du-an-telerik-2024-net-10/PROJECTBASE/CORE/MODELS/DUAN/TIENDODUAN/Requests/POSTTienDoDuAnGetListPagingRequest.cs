namespace MODELS.DUAN.TIENDODUAN.Requests
{
    public class POSTTienDoDuAnGetListPagingRequest : GetListPagingRequest
    {
        public Guid? GiaiDoanId { get; set; }
        public int? LoaiDuAn { get; set; }
    }
}
