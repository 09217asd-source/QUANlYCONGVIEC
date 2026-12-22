using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA.Requests
{
    public class POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraGetListPagingRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; } = Guid.Empty;
    }

    public class POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraGetListPagingRequestValidator : AbstractValidator<POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraGetListPagingRequest>
    {
        public POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraGetListPagingRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
