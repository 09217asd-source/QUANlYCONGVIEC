namespace MODELS.DUAN.QUANLYCONGVIEC.Requests;

public class PostQuanLyCongViecGetAllRequest : GetAllRequest
{
    public Guid? DuAnId { get; set; }
    public string? LoaiNhac { get; set; } = string.Empty;
    public int? SoPhut { get; set; } = 30;
    public Guid? CongViecId { get; set; }
}