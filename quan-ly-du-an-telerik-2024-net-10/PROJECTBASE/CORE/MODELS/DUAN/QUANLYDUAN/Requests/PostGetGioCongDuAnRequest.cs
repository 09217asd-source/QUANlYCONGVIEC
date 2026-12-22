namespace MODELS.DUAN.QUANLYDUAN.Requests;

public class PostGetGioCongDuAnRequest : BaseRequest
{
    public Guid? Id { get; set; }
    public Guid? LoaiCongViecId { get; set; }
    public Guid? NguoiChuTriId { get; set; }
}
