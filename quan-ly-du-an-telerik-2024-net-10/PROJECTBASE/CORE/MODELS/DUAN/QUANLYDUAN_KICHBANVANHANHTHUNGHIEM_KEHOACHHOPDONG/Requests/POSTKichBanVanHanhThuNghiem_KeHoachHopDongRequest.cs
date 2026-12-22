using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Requests
{
    public class POSTKichBanVanHanhThuNghiem_KeHoachHopDongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Kế hoạch, hợp đồng không được để trống")]
        public string KeHoachHopDong { get; set; } = null!;
    }

    public class POSTKichBanVanHanhThuNghiem_KeHoachHopDongRequestValidator : AbstractValidator<POSTKichBanVanHanhThuNghiem_KeHoachHopDongRequest>
    {
        public POSTKichBanVanHanhThuNghiem_KeHoachHopDongRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.KeHoachHopDong).NotEmpty().WithMessage("Kế hoạch, hợp đồng không được để trống");
        }
    }
}
