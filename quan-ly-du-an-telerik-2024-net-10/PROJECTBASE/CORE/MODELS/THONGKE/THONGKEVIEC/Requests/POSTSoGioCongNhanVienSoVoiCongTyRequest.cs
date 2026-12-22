using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.THONGKE.THONGKEVIEC.Requests
{
    public class POSTSoGioCongNhanVienSoVoiCongTyRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }
    }

    public class POSTThongKeSoGioCongNhanVienSoVoiCongTyRequestValidator : AbstractValidator<POSTSoGioCongNhanVienSoVoiCongTyRequest>
    {
        public POSTThongKeSoGioCongNhanVienSoVoiCongTyRequestValidator()
        {
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
        }
    }
}
