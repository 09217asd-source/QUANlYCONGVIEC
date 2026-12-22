namespace MODELS.DUAN.QUANLYCONGVIEC.Requests
{
    public class UpdateTaskStatusRequest
    {
        public Guid Id { get; set; }
        public int FromStatusId { get; set; }
        public int ToStatusId { get; set; }
        public Guid? NguoiKiemTraId { get; set; }
        public Guid? NguoiXuLyLoiId { get; set; }
        public string GhiChu { get; set; }
    }
}