using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.HETHONG.EMAIL.Requests
{
    public class PostEmailRequest : BaseRequest
    {
        public int Id { get; set; } = 0;
        [Required(ErrorMessage = "Nội dung gửi số vi bằng bắt buộc nhập", AllowEmptyStrings = false)]
        public string? GuiSoViBang { get; set; }
        [Required(ErrorMessage = "Nội dung lấy lại mật khẩu bắt buộc nhập", AllowEmptyStrings = false)]
        public string? LayLaiMatKhau { get; set; }
        [Required(ErrorMessage = "Tên người gửi bắt buộc nhập", AllowEmptyStrings = false)]
        public string? Sender { get; set; }
        [Required(ErrorMessage = "Nội dung thông báo hợp đồng bắt buộc nhập", AllowEmptyStrings = false)]
        public string? HopDong { get; set; }
        [Required(ErrorMessage = "Nội dung thông báo công chứng bắt buộc nhập", AllowEmptyStrings = false)]
        public string? CongChung { get; set; }
        [Required(ErrorMessage = "Nội dung thông báo ngăn chặn bắt buộc nhập", AllowEmptyStrings = false)]
        public string? NganChan { get; set; }
        [Required(ErrorMessage = "Nội dung ý kiến, góp ý bắt buộc nhập", AllowEmptyStrings = false)]
        public string? YKien_GopY { get; set; }
    }
    public class PostEmailRequestValidator : AbstractValidator<PostEmailRequest>
    {
        public PostEmailRequestValidator()
        {
            RuleFor(r => r.GuiSoViBang).NotEmpty().WithMessage("Nội dung gửi số vi bằng không được rỗng");
            RuleFor(r => r.LayLaiMatKhau).NotEmpty().WithMessage("Nội dung lấy lại mật khẩu không được rỗng");
            RuleFor(r => r.Sender).NotEmpty().WithMessage("Tên người gửi không được rỗng");
        }
    }
}
