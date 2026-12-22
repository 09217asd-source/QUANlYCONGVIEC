using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.THONGKE.THONGKEVIEC.Requests
{
    public class POSTCaNhanQuaHan2ThangLienTiepRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }
    }

    public class POSTCaNhanQuaHan2ThangLienTiepRequestValidator : AbstractValidator<POSTCaNhanQuaHan2ThangLienTiepRequest>
    {
        public POSTCaNhanQuaHan2ThangLienTiepRequestValidator()
        {
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
        }
    }
}
