using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.THONGKE.THONGKEVIEC.Requests
{
    public class POSTSoGioCongPhongBanSoVoiCongTyRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }
    }

    public class POSTSoGioCongPhongBanSoVoiCongTyRequestValidator : AbstractValidator<POSTSoGioCongPhongBanSoVoiCongTyRequest>
    {
        public POSTSoGioCongPhongBanSoVoiCongTyRequestValidator()
        {
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
        }
    }
}
