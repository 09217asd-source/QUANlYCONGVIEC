using FluentValidation;
using MODELS.DANHMUC.LYDO.Requests;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.NGANHANG.Requests;
public class PostNganHangRequest : BaseRequest
{
	public Guid Id { get; set; }
	public string? Ma { get; set; }
	[Required(AllowEmptyStrings = false, ErrorMessage = "Tên gọi bắt buộc nhập")]
	public string? TenGoi { get; set; }
	public string? TenVietTat { get; set; }
}
public class PostNganHangRequestValidator : AbstractValidator<PostNganHangRequest>
{
    public PostNganHangRequestValidator()
    {
        RuleFor(r => r.Ma).NotEmpty().WithMessage("Mã không được rỗng");
        RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên gọi không được rỗng");
    }
}
