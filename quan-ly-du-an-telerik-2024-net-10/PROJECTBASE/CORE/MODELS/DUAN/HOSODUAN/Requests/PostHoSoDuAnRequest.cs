using FluentValidation;
using MODELS.DANHMUC.PHONGBAN.Requests;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.HOSODUAN.Requests;
public class PostHoSoDuAnRequest : BaseRequest
{
    public Guid Id { get; set; }
    [Required(ErrorMessage = "Dự án bắt buộc chọn")]
    public Guid DuAnId { get; set; }
    [Required(ErrorMessage = "Loại hồ sơ bắt buộc chọn")]
    public Guid LoaiHoSoId { get; set; }
}
public class PostHoSoDuAnRequestValidator : AbstractValidator<PostHoSoDuAnRequest>
{
    public PostHoSoDuAnRequestValidator()
    {
        RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được rỗng");
        RuleFor(r => r.LoaiHoSoId).NotEmpty().WithMessage("Loại hồ sơ không được rỗng");
    }
}
