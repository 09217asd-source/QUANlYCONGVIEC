using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.HOSODUAN.Dtos;
public class MODELHoSoDuAn_TepDinhKem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    [UIHint("ClientUploadFile")]
    public MODELTepDinhKem? TepDinhKem { get; set; }
    public Guid BieuMauId { get; set; }
    public string TenBieuMau { get; set; }
    public string? GhiChu { get; set; }
    public MODELTepDinhKem? TepDinhKemBieuMau { get; set; }
    public string FolderUpload { get; set; } = Guid.NewGuid().ToString();
}
