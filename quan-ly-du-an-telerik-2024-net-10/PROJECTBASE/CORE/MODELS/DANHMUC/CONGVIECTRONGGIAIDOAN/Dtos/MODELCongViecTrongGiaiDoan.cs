namespace MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Dtos;

public class MODELCongViecTrongGiaiDoan : MODELBase
{
    public Guid Id { get; set; }
    public string? Ma { get; set; }
    public string TenGoi { get; set; } = null!;
    public Guid GiaiDoanId { get; set; }
    public string? GiaiDoan { get; set; } = string.Empty;
    /// <summary>
    /// Chỉ lấy số hóa, chinh lý cho chí phí dự án của chị Hiền
    /// </summary>
    public bool IsSoHoaChinhLy { get; set; } = false;
}