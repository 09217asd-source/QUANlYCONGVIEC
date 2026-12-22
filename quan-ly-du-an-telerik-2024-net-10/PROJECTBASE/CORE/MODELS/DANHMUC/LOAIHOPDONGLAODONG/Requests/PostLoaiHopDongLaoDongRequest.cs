using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.LOAIHOPDONGLAODONG.Requests
{
    public class PostLoaiHopDongLaoDongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã loại hợp đồng lao động không được rỗng")]
        public string Ma { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên loại hợp đồng lao động không được rỗng")]
        public string TenGoi { get; set; } = null!;

        public string? GhiChu { get; set; }
    }

    public class PostLoaiHopDongLaoDongRequestValidator : AbstractValidator<PostLoaiHopDongLaoDongRequest>
    {
        public PostLoaiHopDongLaoDongRequestValidator()
        {
            RuleFor(r => r.Ma)
                .NotEmpty().WithMessage("Mã loại hợp đồng lao động không được rỗng")
                .MaximumLength(256).WithMessage("Mã loại hợp đồng lao động tối đa 256 ký tự");

            RuleFor(r => r.TenGoi)
                .NotEmpty().WithMessage("Tên loại hợp đồng lao động không được rỗng")
                .MaximumLength(500).WithMessage("Tên loại hợp đồng lao động tối đa 500 ký tự");
        }
    }
}
