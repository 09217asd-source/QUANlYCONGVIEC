namespace MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;

public class PostQuanLyCongViec_LoiGetListRequest : GetListPagingRequest
{
    public Guid? CongViecId { get; set; }
    public Guid? ChiTietCongViecId { get; set; }
    public Guid? TaiKhoanId { get; set; }
    
}