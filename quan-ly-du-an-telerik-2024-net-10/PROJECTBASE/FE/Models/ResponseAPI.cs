using Kendo.Mvc.UI;

namespace FE.Models
{
    public class ResponseAPI : MODELS.BASE.MODELAPIBasic
    {
        
    }
    public class MODELTaskGantt : IGanttTask
    {
        public Guid Id { get; set; }
        public string Title { get; set; }          // = TenDuAn
        public DateTime Start { get; set; }        // = ThoiGianBatDau
        public DateTime End { get; set; }          // = ThoiGianKetThuc
        public bool Summary { get; set; }
        public bool Expanded { get; set; } = true;
        public Guid? ParentId { get; set; }

        public decimal PercentComplete { get; set; }
        public int OrderId { get; set; }
        public string? ChuDauTu { get; set; }
        public string? NguoiChuTri { get; set; }
        public string? GiaiDoan { get; set; }
        public string? Tinh { get; set; }
    }
    public class MODELGanttLienKet : IGanttDependency
    {
        public Guid Id { get; set; }
        public Guid PredecessorId { get; set; }
        public Guid SuccessorId { get; set; }
        public DependencyType Type { get; set; }
    }

}
