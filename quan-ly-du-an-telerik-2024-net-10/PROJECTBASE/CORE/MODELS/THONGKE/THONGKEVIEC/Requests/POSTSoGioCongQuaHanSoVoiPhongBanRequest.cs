using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.THONGKE.THONGKEVIEC.Requests
{
    public class POSTSoGioCongQuaHanSoVoiPhongBanRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Phòng ban không được để trống")]
        public Guid? PhongBanId { get; set; }
    }

    public class POSTSoGioCongQuaHanSoVoiPhongBanRequestValidator : AbstractValidator<POSTSoGioCongQuaHanSoVoiPhongBanRequest>
    {
        public POSTSoGioCongQuaHanSoVoiPhongBanRequestValidator()
        {
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
            RuleFor(x => x.PhongBanId).NotEmpty().WithMessage("Phòng ban không được để trống");
        }
    }
}
