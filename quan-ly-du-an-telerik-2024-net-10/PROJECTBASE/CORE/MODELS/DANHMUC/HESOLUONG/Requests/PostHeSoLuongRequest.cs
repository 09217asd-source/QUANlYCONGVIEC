using FluentValidation;
using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.HESOLUONG.Requests
{
    public class PostHeSoLuongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn chức danh")]
        public Guid ChucDanhId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã ngạch không được để trống")]
        public string MaNgach { get; set; } = string.Empty;

        [Required(ErrorMessage = "Bậc lương không được để trống")]
        public double BacLuong { get; set; }

        public double? HeSoLuong { get; set; }

        public bool BacCuoi { get; set; } = false;

        public double? PhanTramThamNien_BatDau { get; set; }

        public double? PhanTramThamNien_Nam { get; set; }

        public string? GhiChu { get; set; }
    }

    public class PostHeSoLuongRequestValidator : AbstractValidator<PostHeSoLuongRequest>
    {
        public PostHeSoLuongRequestValidator()
        {
            RuleFor(r => r.ChucDanhId).NotEmpty().WithMessage("Chức danh không được rỗng");
            RuleFor(r => r.MaNgach).NotEmpty().WithMessage("Mã ngạch không được rỗng");
            RuleFor(r => r.BacLuong).GreaterThan(0).WithMessage("Bậc lương phải lớn hơn 0");
        }
    }
}
