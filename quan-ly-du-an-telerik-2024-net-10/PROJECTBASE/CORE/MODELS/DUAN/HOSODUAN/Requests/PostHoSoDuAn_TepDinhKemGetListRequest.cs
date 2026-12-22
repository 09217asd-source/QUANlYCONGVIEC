namespace MODELS.DUAN.HOSODUAN.Requests;
public class PostHoSoDuAn_TepDinhKemGetListRequest : GetListPagingRequest
{
    public Guid HoSoDuAnId { get; set; }
    public Guid LoaiHoSoId { get; set; }
}
