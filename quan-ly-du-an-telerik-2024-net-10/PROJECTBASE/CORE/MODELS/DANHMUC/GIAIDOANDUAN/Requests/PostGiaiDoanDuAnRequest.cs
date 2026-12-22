using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.GIAIDOANDUAN.Requests;
public class PostGiaiDoanDuAnRequest : BaseRequest
{
    public Guid Id { get; set; }
    public string? Ma { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Tên gọi bắt buộc nhập")]
    public string? TenGoi { get; set; }
}
public class PostGiaiDoanRequestValidator : AbstractValidator<PostGiaiDoanDuAnRequest>
{
    public PostGiaiDoanRequestValidator()
    {
        RuleFor(r => r.Ma).NotEmpty().WithMessage("Tên gọi không được rỗng");
        RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên gọi không được rỗng");
    }
}