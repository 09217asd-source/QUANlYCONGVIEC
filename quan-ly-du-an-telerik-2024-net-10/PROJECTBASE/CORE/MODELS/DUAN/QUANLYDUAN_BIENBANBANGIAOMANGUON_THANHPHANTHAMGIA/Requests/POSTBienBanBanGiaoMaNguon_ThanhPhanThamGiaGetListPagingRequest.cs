namespace MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA.Requests
{
    public class POSTBienBanBanGiaoMaNguon_ThanhPhanThamGiaGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; }
    }
}
