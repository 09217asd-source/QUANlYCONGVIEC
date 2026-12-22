namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class KanbanBoardVm
    {
        public Guid? DuAnId { get; set; }
        public string? Keyword { get; set; }
        public Guid? CongViecId { get; set; }
        public List<KanbanColumnVm> Columns { get; set; } = new();
        public bool ShowDone { get; set; }
    }
}
