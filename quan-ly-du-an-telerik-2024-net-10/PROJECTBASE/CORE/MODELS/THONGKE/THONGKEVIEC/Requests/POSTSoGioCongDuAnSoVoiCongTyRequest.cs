using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.THONGKE.THONGKEVIEC.Requests
{
    public class POSTSoGioCongDuAnSoVoiCongTyRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }
    }

    public class POSTSoGioCongDuAnSoVoiCongTyRequestValidator : AbstractValidator<POSTSoGioCongDuAnSoVoiCongTyRequest>
    {
        public POSTSoGioCongDuAnSoVoiCongTyRequestValidator()
        {
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
        }
    }
}
