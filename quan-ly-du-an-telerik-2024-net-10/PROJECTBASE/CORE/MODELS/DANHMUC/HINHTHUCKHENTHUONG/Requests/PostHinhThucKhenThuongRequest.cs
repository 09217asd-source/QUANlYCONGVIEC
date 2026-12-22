using FluentValidation;
using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.HINHTHUCKHENTHUONG.Requests
{
    public class PostHinhThucKhenThuongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public string? Ma { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên hình thức khen thưởng bắt buộc nhập")]
        public string TenGoi { get; set; } = string.Empty;

        public string? MoTa { get; set; }
    }

    public class PostHinhThucKhenThuongRequestValidator : AbstractValidator<PostHinhThucKhenThuongRequest>
    {
        public PostHinhThucKhenThuongRequestValidator()
        {
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên hình thức khen thưởng không được rỗng");
        }
    }
}
