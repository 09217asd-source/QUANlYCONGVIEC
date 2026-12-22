namespace MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Requests
{
    public class POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; } = Guid.Empty;
    }
}
