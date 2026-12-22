using MODELS.BASE;

namespace MODELS.NGHIEPVU.HOSOMAU.Requests;
public class PostHoSoMau_BieuMauRequest : BaseRequest
{
    public string? TenBieuMau { get; set; }
    public MODELTepDinhKem TepDinhKem { get; set; } = new();
    public Guid TepDinhKemId { get; set; }
}
