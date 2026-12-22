using FluentValidation;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PCCOMTRUA.Requests
{
    public class PostPhuCapComTruaChiTietRequest
    {
        public Guid Id { get; set; }
        public Guid PhuCapId { get; set; }

        [UIHint("ClientThamNien")]
        public int Nam { get; set; }

        [UIHint("ClientPhuCap")]
        public int PhuCap { get; set; }

        public bool IsDeleted { get; set; } = false;
    }

    public class PostPhuCapComTruaChiTietRequestValidator : AbstractValidator<PostPhuCapComTruaChiTietRequest>
    {
        public PostPhuCapComTruaChiTietRequestValidator()
        {
            RuleFor(x => x.Nam).GreaterThanOrEqualTo(0).WithMessage("Năm phải lớn hơn hoặc bằng 0");
            RuleFor(x => x.PhuCap).GreaterThanOrEqualTo(0).WithMessage("Phụ cấp phải lớn hơn hoặc bằng 0");
        }
    }
}
