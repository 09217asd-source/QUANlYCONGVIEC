using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.THONGKE.THONGKEVIEC.Requests
{
    public class POSTNhanVienCoSoGioVuotMucChuanRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }

        public Guid? PhongBanId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian không được để trống")]
        public DateTime? ThoiGian { get; set; }
    }

    public class POSTNhanVienCoSoGioVuotMucChuanRequestValidator : AbstractValidator<POSTNhanVienCoSoGioVuotMucChuanRequest>
    {
        public POSTNhanVienCoSoGioVuotMucChuanRequestValidator()
        {
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
            RuleFor(x => x.ThoiGian).NotEmpty().WithMessage("Thời gian không được để trống");
        }
    }
}
