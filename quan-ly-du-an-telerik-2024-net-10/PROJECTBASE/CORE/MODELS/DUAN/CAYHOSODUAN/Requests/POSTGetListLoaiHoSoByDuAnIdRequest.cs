using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.CAYHOSODUAN.Requests
{
    public class POSTGetListLoaiHoSoByDuAnIdRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }
    }

    public class POSTGetListLoaiHoSoByDuAnIdRequestValidator : AbstractValidator<POSTGetListLoaiHoSoByDuAnIdRequest>
    {
        public POSTGetListLoaiHoSoByDuAnIdRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
