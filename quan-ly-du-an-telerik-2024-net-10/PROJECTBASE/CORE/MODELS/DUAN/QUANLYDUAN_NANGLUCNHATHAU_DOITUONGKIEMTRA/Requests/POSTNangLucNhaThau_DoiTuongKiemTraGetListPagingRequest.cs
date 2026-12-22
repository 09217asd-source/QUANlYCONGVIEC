namespace MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Requests
{
    public class POSTNangLucNhaThau_DoiTuongKiemTraGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; } = Guid.Empty;
    }
}
