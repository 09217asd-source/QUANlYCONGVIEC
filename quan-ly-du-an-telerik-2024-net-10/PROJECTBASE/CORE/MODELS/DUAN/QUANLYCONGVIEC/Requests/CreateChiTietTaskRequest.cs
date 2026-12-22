namespace MODELS.DUAN.QUANLYCONGVIEC.Requests
{
    public class CreateChiTietTaskRequest
    {
        public Guid ParentTaskId { get; set; }
        public string TenCongViec { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public DateTime? DuKienTuNgay { get; set; }
        public DateTime? DuKienDenNgay { get; set; }
        public double GioCongDuKien { get; set; }
        public string GhiChu { get; set; }
    }
}