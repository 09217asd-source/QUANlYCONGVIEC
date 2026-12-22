namespace MODELS.DUAN.HOSODUAN.Dtos;

public class MODELHoSoDuAn_TepDinhKem_SP
{
    public Guid Id { get; set; }

    public Guid LienKetId { get; set; }

    public Guid BieuMauId { get; set; }

    public string GhiChu { get; set; } = null!;

    public string TenFile { get; set; } = null!;

    public string TenMoRong { get; set; } = null!;

    public double DoLon { get; set; }

    public string Url { get; set; } = null!;
    public string TenBieuMau { get; set; }
    public string TenTapTinFullBieuMau { get; set; }
    public string UrlBieuMau { get; set; }
}