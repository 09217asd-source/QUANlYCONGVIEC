namespace MODELS.DUAN.CAYDUAN.CHIPHI.Requests
{
    public class POSTCayDuAn_ChiPhiGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; }
        public Guid? LoaiChiPhiId { get; set; }
    }
}
