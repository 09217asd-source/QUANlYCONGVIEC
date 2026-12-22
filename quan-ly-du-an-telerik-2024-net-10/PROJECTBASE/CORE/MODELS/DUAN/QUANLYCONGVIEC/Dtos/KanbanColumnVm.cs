namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class KanbanColumnVm
    {
        public int TrangThaiId { get; set; }
        public string Title { get; set; } = string.Empty;
        public string CssClass { get; set; } = string.Empty;
        public int ColumnOrder { get; set; }
        public List<KanbanTaskCardVm> Cards { get; set; } = new();
    }
}
