using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.THONGKE.THONGKEVIEC.Requests
{
    public class POSTSoGioOTCaNhanRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }

        public Guid? PhongBanId { get; set; }
    }

    public class POSTThongKeSoGioOTCaNhanRequestValidator : AbstractValidator<POSTSoGioOTCaNhanRequest>
    {
        public POSTThongKeSoGioOTCaNhanRequestValidator()
        {
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
        }
    }
}
