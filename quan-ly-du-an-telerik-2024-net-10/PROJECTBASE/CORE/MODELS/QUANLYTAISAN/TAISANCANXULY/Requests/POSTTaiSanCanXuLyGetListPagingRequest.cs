namespace MODELS.QUANLYTAISAN.TAISANCANXULY.Requests
{
    public class POSTTaiSanCanXuLyGetListPagingRequest : GetListPagingRequest
    {
        public Guid? LoaiXuLyId { get; set; }
        public int? TinhTrangId { get; set; }
    }
}
