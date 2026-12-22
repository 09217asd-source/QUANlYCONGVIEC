namespace MODELS.TAICHINH.QUANLYTHU.Requests;
public class PostQuanLyThuChiTietGetListRequest : GetListPagingRequest
{
    public Guid PhieuThuId { get; set; }
}
