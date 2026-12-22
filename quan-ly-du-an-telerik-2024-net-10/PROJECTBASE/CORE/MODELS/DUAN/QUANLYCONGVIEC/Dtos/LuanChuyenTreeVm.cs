namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class LuanChuyenTreeVm
    {
        public Guid CongViecId { get; set; }
        public List<LuanChuyenNodeVm> Roots { get; set; } = new();
        public DateTime? MaxStartTime { get; set; }
    }
}
