using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.KEHOACHMAU_CHITIET.Dtos;

public class MODELKEHOACHMAU_CHITIET : MODELBase
{
    public Guid Id { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Kế hoạch bắt buộc nhập")]
    public Guid KeHoachMauId { get; set; }
    public string? KeHoachMauText { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Giai đoạn bắt buộc nhập")]
    public Guid GiaiDoanId { get; set; }
    public string? GiaiDoanText { get; set; }
}