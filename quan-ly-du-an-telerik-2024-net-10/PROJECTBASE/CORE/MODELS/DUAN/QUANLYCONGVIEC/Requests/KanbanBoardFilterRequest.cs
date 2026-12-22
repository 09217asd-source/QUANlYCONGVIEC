namespace MODELS.DUAN.QUANLYCONGVIEC.Requests
{
    public class KanbanBoardFilterRequest
    {
        public Guid? DuAnId { get; set; }
        public string Keyword { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public Guid? NguoiKiemTraId { get; set; }
        public Guid? AssignTo { get; set; }
        public Guid? CongViecId { get; set; }

        public int? TrangThaiId { get; set; }
        public bool ChiQuaHan { get; set; }
        public bool ChiViecCuaToi { get; set; }
        public bool AnHoanThanh { get; set; }
        public bool OnlyParent { get; set; } = true;
        public int TakePerColumn { get; set; } = 30;
    }
}