using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA.Requests
{
    public class POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đối tượng kiểm tra không được để trống")]
        public string DoiTuongKiemTra { get; set; } = null!;
    }

    public class POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraRequestValidator : AbstractValidator<POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraRequest>
    {
        public POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.DoiTuongKiemTra).NotEmpty().WithMessage("Đối tượng kiểm tra không được để trống");
        }
    }
}
