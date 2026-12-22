namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class LuanChuyenEventVm
    {
        public Guid EventId { get; set; }
        public Guid? ParentEventId { get; set; }
        public Guid CongViecId { get; set; }

        public Guid? ChiTietCongViecId { get; set; }
        public Guid? LoiId { get; set; }

        public string EventType { get; set; }
        public string Title { get; set; }
        public string Description { get; set; }

        public string FromUser { get; set; }
        public string ToUser { get; set; }
        public string RoleCode { get; set; }

        public double? SoGioCong { get; set; }
        public double? SoGioTest { get; set; }
        public double? SoGioFix { get; set; }

        public DateTime? EventTime { get; set; }
        public string StatusText { get; set; }
        public bool IsError { get; set; }

        public int SortGroup { get; set; }
        public int SortOrder { get; set; }
    }
}