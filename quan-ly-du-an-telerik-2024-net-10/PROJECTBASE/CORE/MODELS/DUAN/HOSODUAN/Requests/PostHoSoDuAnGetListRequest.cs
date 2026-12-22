namespace MODELS.DUAN.HOSODUAN.Requests;

public class PostHoSoDuAnGetListRequest : GetListPagingRequest
{
    public Guid? LoaiHoSoId { get; set; }
    public Guid? DuAnId { get; set; }
}