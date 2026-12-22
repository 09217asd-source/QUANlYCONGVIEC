namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class TreeLuanChuyenDuAnItem
    {
        public Guid Id { get; set; }
        public Guid? ParentId { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? CongViecId { get; set; }
        public Guid? ChiTietCongViecId { get; set; }
        public Guid? LoiId { get; set; }
        public Guid? PhanHoiId { get; set; }

        public string NodeType { get; set; } = "";
        public string NodeName { get; set; } = "";
        public string? Avatar { get; set; }
        public string MoTa { get; set; } = "";
        public DateTime? StartTime { get; set; }
        public decimal? SoGioCong { get; set; }
        public string TinhTrang { get; set; } = "";
        public decimal? TienDo { get; set; }
        public int? LevelNode { get; set; }
        public bool? HasChildren { get; set; }
        public long? SortOrder { get; set; }
        public string ActionHtml { get; set; } = "";
    }


}