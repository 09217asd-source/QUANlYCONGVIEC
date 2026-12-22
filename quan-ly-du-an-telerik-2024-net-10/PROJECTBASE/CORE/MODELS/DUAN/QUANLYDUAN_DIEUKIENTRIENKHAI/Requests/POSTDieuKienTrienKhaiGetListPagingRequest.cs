namespace MODELS.DUAN.QUANLYDUAN_DIEUKIENTRIENKHAI.Requests
{
    public class POSTDieuKienTrienKhaiGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; } = Guid.Empty;
    }
}
