namespace MODELS.DUAN.QUYTRINHDONG;

public class PostQuyTrinhDongViecRequest
{
    public Guid Id { get; set; }
    public int Revision { get; set; }
    public Guid YeuCauId { get; set; }
    public string Lenh { get; set; } = "";
    public string? NoiDung { get; set; }
    public Guid? NguoiId { get; set; }
    public decimal SoGio { get; set; }
}
