using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.LOAIHANGHOA.Requests
{
    public class POSTLoaiHangHoaRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã không được để trống")]
        public string Ma { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên gọi không được để trống")]
        public string TenGoi { get; set; } = null!;

        public string? GhiChu { get; set; }
    }

    public class POSTLoaiHangHoaRequestValidator : AbstractValidator<POSTLoaiHangHoaRequest>
    {
        public POSTLoaiHangHoaRequestValidator()
        {
            RuleFor(x => x.Ma).NotEmpty().WithMessage("Mã không được để trống");
            RuleFor(x => x.TenGoi).NotEmpty().WithMessage("Tên gọi không được để trống");
        }
    }
}
