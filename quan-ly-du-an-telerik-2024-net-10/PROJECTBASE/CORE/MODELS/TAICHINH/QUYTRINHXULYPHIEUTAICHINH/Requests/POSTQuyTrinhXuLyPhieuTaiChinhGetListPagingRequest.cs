namespace MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Requests
{
    public class POSTQuyTrinhXuLyPhieuTaiChinhGetListPagingRequest : GetListPagingRequest
    {
        public int? LoaiPhieuTaiChinhId { get; set; }
        public bool? TrangThai { get; set; }
    }
}
