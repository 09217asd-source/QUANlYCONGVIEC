using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.THONGKE.THONGKEVIEC.Requests
{
    public class POSTSoDuAnQuaHanSoVoiCongTyRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }
    }

    public class POSTSoDuAnQuaHanSoVoiCongTyRequestValidator : AbstractValidator<POSTSoDuAnQuaHanSoVoiCongTyRequest>
    {
        public POSTSoDuAnQuaHanSoVoiCongTyRequestValidator()
        {
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
        }
    }
}
