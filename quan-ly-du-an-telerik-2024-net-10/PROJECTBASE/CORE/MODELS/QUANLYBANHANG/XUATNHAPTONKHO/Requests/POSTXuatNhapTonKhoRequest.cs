using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYBANHANG.XUATNHAPTONKHO.Requests
{
    public class POSTXuatNhapTonKhoRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Từ ngày không được để trống")]
        public DateTime? TuNgay { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đến ngày không được để trống")]
        public DateTime? DenNgay { get; set; }
    }

    public class POSTXuatNhapTonKhoRequestValidator : AbstractValidator<POSTXuatNhapTonKhoRequest>
    {
        public POSTXuatNhapTonKhoRequestValidator()
        {
            RuleFor(x => x.TuNgay).NotEmpty().WithMessage("Từ ngày không được để trống");
            RuleFor(x => x.DenNgay).NotEmpty().WithMessage("Đến ngày không được để trống");
        }
    }
}
