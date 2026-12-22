using MODELS.BASE;

namespace MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;

public class MODELQuanLyCongViec_Loi : MODELBase
{
    public Guid Id { get; set; }
    public Guid CongViecId { get; set; }
    public Guid ChiTietCongViecId { get; set; }
    public string? TenChiTietCongViec { get; set; }
    public string? TenGoi { get; set; } = string.Empty;
    public string? MoTa { get; set; } = string.Empty;
    public string? ActionHtml { get; set; } = string.Empty;
    public DateTime? NgayFix { get; set; }
    public string NgayFixText
    {
        get
        {
            return NgayFix.HasValue ? NgayFix.Value.ToString("dd/MM/yyyy") : "";
        }
    }
    public double SoGioFix { get; set; }
    public DateTime? NgayTest { get; set; }
    public double SoGioTest { get; set; }
    public int? MucDoId { get; set; }
    public bool IsCoLoi { get; set; } = false;
    public bool IsOT { get; set; } = false;
    public int? LoaiKetQuaId { get; set; }
    public bool? TrangThaiId { get; set; }
    public Guid? ParentLoiId { get; set; }
    public int LanXuLy { get; set; }
    public int? TrangThaiXuLyId { get; set; }
    public List<MODELTepDinhKem> ListTepDinhKemLoi { get; set; }
}