namespace MODELS.DUAN.QUANLYDUAN_VATUTHIETBIPHANMEM_DOITUONGKIEMTRA.Requests
{
    public class POSTVatTuThietBiPhanMem_DoiTuongKiemTraGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; } = Guid.Empty;
    }
}
