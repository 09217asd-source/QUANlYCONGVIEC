using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Requests;
public class PostCongViecTrongGiaiDoanRequest : BaseRequest
{
    public Guid Id { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Mã bắt buộc nhập")]
    public string? Ma { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Tên gọi bắt buộc nhập")]
    public string? TenGoi { get; set; }
    [Required(ErrorMessage = "Giai đoạn bắt buộc chọn")]
    public Guid? GiaiDoanId { get; set; }

    /// <summary>
    /// Chỉ lấy số hóa, chinh lý cho chí phí dự án của chị Hiền
    /// </summary>
    public bool IsSoHoaChinhLy { get; set; } = false;
}

public class PostCongViecTrongGiaiDoanValidator : AbstractValidator<PostCongViecTrongGiaiDoanRequest>
{
    public PostCongViecTrongGiaiDoanValidator()
    {
        RuleFor(x => x.GiaiDoanId).NotEqual(Guid.Empty).WithMessage("Giai đoạn bắt buộc chọn");
    }
}
