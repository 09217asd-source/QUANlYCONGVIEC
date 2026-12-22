namespace MODELS.DUAN.HOSODUAN.Dtos;
public class MODELHoSoDuAn_Export
{
    public string? MaDuAn { get; set; }
    public string? DuAn { get; set; }
    public List<MODELHoSoDuAn_TepDinhKem_Export> TepDinhKem { get; set; } = [];
}

public class MODELHoSoDuAn_TepDinhKem_Export
{
    public int STT { get; set; }
    public string? TenBieuMau { get; set; }
    public string? TenFile { get; set; }
    public string? TenMoRong { get; set; }
    public string? Url { get; set; }
    public string? IsDone { get; set; }
}
