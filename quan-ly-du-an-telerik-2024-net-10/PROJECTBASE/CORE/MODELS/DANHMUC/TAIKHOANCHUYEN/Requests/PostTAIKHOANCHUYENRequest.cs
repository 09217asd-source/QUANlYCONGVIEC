using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.TAIKHOANCHUYEN.Requests
{
    public class PostTAIKHOANCHUYENRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid NganHangId { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Số tài khoản không được rỗng")]
        public string SoTaiKhoan { get; set; } = null!;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên tài khoản không được rỗng")]
        public string ChuTaiKhoan { get; set; } = null!;
        public string? TenChiNhanh { get; set; }
    }
    public class PostTAIKHOANCHUYENRequestValidator : AbstractValidator<PostTAIKHOANCHUYENRequest>
    {
        public PostTAIKHOANCHUYENRequestValidator()
        {
			
        }
    }
}