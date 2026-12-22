namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class LuanChuyenNodeVm
    {
        public Guid NodeId { get; set; }
        public Guid? ParentNodeId { get; set; }
        public Guid? RefId { get; set; }
        public string NodeType { get; set; } = string.Empty;
        public string NodeName { get; set; } = string.Empty;
        public string MoTa { get; set; } = string.Empty;
        public DateTime StartTime { get; set; }
        public decimal SoGioCong { get; set; }
        public string TinhTrang { get; set; } = string.Empty;
        public long SortOrder { get; set; }
        public List<LuanChuyenNodeVm> Children { get; set; } = new();
    }
}
