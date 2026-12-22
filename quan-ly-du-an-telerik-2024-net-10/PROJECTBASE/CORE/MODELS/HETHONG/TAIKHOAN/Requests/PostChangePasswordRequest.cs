using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.HETHONG.TAIKHOAN.Requests
{
    public class PostChangePasswordRequest
    {
        public Guid? Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mật khẩu cũ bắt buộc nhập")]
        public string? MatKhauCu { get; set; } = string.Empty;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mật khẩu mới bắt buộc nhập")]
        public string? MatKhauMoi { get; set; } = string.Empty;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Nhắc lại mật khẩu bắt buộc nhập")]
        public string? XacNhanMatKhauMoi { get; set; } = string.Empty;
    }

    public class PostChangePasswordRequestValidator : AbstractValidator<PostChangePasswordRequest>
    {
        public PostChangePasswordRequestValidator()
        {
            RuleFor(r => r.Id).NotNull().WithMessage("Id không được rỗng");
            RuleFor(r => r.MatKhauCu).NotEmpty().WithMessage("Mật khẩu cũ không được rỗng");
            RuleFor(r => r.MatKhauMoi).NotEmpty().WithMessage("Mật khẩu mới không được rỗng");
        }
    }
}
