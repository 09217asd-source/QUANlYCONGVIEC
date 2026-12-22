using System.ComponentModel.DataAnnotations;
using MODELS.BASE;

namespace MODELS.NGHIEPVU.HOSOMAU.Dtos;
public class MODELHoSoMau_BieuMau : MODELBase
{
    public string? TenBieuMau { get; set; }
    public string FolderUpload { get; set; } = Guid.NewGuid().ToString();
    [UIHint("ClientUploadFile")]
    public MODELTepDinhKem? TepDinhKem { get; set; }
}
