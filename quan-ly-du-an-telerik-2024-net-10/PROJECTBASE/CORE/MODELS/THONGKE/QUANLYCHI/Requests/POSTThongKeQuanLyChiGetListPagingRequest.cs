namespace MODELS.THONGKE.QUANLYCHI.Requests
{
    public class POSTThongKeQuanLyChiGetListPagingRequest
    {
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public Guid? NguoiChiId { get; set; }
        public int? LoaiPhieuThuId { get; set; }
        public Guid? DuAnId { get; set; }
    }
}
