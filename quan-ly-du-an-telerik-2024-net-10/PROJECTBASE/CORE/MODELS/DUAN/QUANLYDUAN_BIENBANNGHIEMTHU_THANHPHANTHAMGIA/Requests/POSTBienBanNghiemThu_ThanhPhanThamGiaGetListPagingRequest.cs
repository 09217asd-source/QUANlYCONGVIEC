namespace MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA.Requests
{
    public class POSTBienBanNghiemThu_ThanhPhanThamGiaGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; }
    }
}
