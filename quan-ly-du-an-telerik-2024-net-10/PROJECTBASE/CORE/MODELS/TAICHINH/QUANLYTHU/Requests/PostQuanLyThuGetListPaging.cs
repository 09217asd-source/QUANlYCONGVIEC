namespace MODELS.TAICHINH.QUANLYTHU.Requests
{
    public class PostQuanLyThuGetListPaging : GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
        public int? PhuongThucThanhToan { get; set; }
    }
}