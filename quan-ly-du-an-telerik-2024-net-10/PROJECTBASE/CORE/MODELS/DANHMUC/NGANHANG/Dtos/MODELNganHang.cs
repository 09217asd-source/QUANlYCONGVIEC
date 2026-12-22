namespace MODELS.DANHMUC.NGANHANG.Dtos;

public class MODELNganHang : MODELBase
{
	public Guid Id { get; set; }
	public string? Ma { get; set; }
	public string? TenGoi { get; set; }
	public string? TenVietTat { get; set; }
}