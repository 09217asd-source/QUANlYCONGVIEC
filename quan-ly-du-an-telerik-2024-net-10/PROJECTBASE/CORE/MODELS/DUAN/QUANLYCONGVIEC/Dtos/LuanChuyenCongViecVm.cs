namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class LuanChuyenCongViecVm
    {
        public Guid CongViecId { get; set; }
        public string TenCongViec { get; set; }
        public string DuAn { get; set; }
        public string NguoiThucHien { get; set; }
        public string NguoiKiemTra { get; set; }
        public string AssignTo { get; set; }
        public int? TrangThaiId { get; set; }

        public List<LuanChuyenEventVm> Events { get; set; } = new();
    }
}