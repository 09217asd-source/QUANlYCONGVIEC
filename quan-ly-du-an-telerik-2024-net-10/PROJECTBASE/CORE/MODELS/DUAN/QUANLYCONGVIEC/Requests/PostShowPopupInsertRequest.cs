namespace MODELS.DUAN.QUANLYCONGVIEC.Requests
{
    public class PostShowPopupInsertRequest
    {
        public Guid? DuAnId { get; set; }
        public Guid? GiaiDoanId { get; set; }
        public Guid? CongViecGiaiDoanId { get; set; }
        public bool IsRefresh { get; set; } = true;
        public string? TenCongViec { get; set; }
        public Guid? NguoiKiemTraId { get; set; }
        public string? GhiChu { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public Guid? YeuCauId { get; set; }
        public bool IsDashboard { get; set; } = false;
    }
}
