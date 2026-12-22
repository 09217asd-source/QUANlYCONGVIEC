namespace MODELS.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA.Requests
{
    public class POSTThanhPhanThamGiaGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; }
    }
}
