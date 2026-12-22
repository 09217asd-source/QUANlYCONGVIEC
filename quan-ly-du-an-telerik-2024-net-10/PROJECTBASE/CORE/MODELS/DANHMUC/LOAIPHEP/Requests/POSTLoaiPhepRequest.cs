using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.LOAIPHEP.Requests
{
    public class POSTLoaiPhepRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên gọi không được để trống")]
        public string TenGoi { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian nghỉ không được để trống")]
        public int ThoiGianNghiToiDa1Nam { get; set; }

        public string? GhiChu { get; set; }
    }

    public class POSTLoaiPhepRequestValidator : AbstractValidator<POSTLoaiPhepRequest>
    {
        public POSTLoaiPhepRequestValidator()
        {
            RuleFor(x => x.TenGoi).NotEmpty().WithMessage("Tên gọi không được để trống");
            RuleFor(x => x.ThoiGianNghiToiDa1Nam).NotEmpty().WithMessage("Thời gian nghỉ không được để trống");
        }
    }
}
