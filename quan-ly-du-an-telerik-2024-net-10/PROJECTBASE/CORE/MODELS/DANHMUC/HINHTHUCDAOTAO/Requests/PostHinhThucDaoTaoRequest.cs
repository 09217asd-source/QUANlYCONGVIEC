using FluentValidation;
using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.HINHTHUCDAOTAO.Requests
{
    public class PostHinhThucDaoTaoRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public string? Ma { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên hình thức đào tạo bắt buộc nhập")]
        public string TenGoi { get; set; } = string.Empty;

        public string? GhiChu { get; set; }
    }

    public class PostHinhThucDaoTaoRequestValidator : AbstractValidator<PostHinhThucDaoTaoRequest>
    {
        public PostHinhThucDaoTaoRequestValidator()
        {
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên hình thức đào tạo không được rỗng");
        }
    }
}
