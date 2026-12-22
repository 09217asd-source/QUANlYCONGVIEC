namespace MODELS.DUAN.CAYHOSODUAN.Requests
{
    public class POSTGetListTaiLieuPagingRequest : GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
        public Guid? LoaiHoSoId { get; set; }
    }
}
