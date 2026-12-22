using FluentValidation;
using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.DANHHIEUKHENTHUONG.Requests
{
    public class PostDanhHieuKhenThuongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public string? Ma { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên danh hiệu khen thưởng bắt buộc nhập")]
        public string TenGoi { get; set; } = string.Empty;

        public string? MoTa { get; set; }
    }

    public class PostDanhHieuKhenThuongRequestValidator : AbstractValidator<PostDanhHieuKhenThuongRequest>
    {
        public PostDanhHieuKhenThuongRequestValidator()
        {
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên danh hiệu khen thưởng không được rỗng");
        }
    }
}
