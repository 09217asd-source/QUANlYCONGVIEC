using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_PHANCONGNHANSU.Requests
{
    public class POSTPhanCongNhanSuRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Nhân sự không được để trống")]
        public Guid NhanSuId { get; set; }
    }

    public class POSTPhanCongNhanSuRequestValidator : AbstractValidator<POSTPhanCongNhanSuRequest>
    {
        public POSTPhanCongNhanSuRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.NhanSuId).NotEmpty().WithMessage("Nhân sự không được để trống");
        }
    }
}
