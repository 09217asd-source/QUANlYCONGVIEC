using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_DIEUKIENTRIENKHAI.Requests
{
    public class POSTDieuKienTrienKhaiRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Điều kiện triển khai không được để trống")]
        public string DieuKienTrienKhai { get; set; } = null!;
    }

    public class POSTDieuKienTrienKhaiRequestValidator : AbstractValidator<POSTDieuKienTrienKhaiRequest>
    {
        public POSTDieuKienTrienKhaiRequestValidator()
        {
            RuleFor(x => x.DieuKienTrienKhai)
                .NotEmpty().WithMessage("Điều kiện triển khai không được để trống");
        }
    }
}
