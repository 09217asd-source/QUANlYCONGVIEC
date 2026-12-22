using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.KEHOACHMAU_CHITIET.Requests;

public class PostKEHOACHMAU_CHITIETRequest : BaseRequest
{
    public Guid Id { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Kế hoạch bắt buộc nhập")]
    public Guid KeHoachMauId { get; set; }
    public string? KeHoachMauText { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Giai đoạn bắt buộc nhập")]
    public Guid GiaiDoanId { get; set; }
    public string? GiaiDoanText { get; set; }
}

public class PostKEHOACHMAU_CHITIETRequestValidator : AbstractValidator<PostKEHOACHMAU_CHITIETRequest>
{
    public PostKEHOACHMAU_CHITIETRequestValidator()
    {
        RuleFor(r => r.KeHoachMauId).NotEmpty().WithMessage("Kế hoạch bắt buộc chọn");
        RuleFor(r => r.GiaiDoanId).NotEmpty().WithMessage("Giai đoạn bắt buộc chọn");
    }
}