using MODELS.BASE;

namespace MODELS.DUAN.HOSODUAN.Requests;
public class PostHoSoDuAn_TepDinhKemRequest : BaseRequest
{
    public Guid BieuMauId { get; set; }
    public string? GhiChu { get; set; }
    public MODELTepDinhKem TepDinhKem { get; set; } = new();
    public Guid TepDinhKemId { get; set; }
}
