namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class DashboardFilterVm
    {
        public Guid? DuAnId { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public Guid? NguoiKiemTraId { get; set; }
        public Guid? AssignTo { get; set; }
        public string? Keyword { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
    }
}
