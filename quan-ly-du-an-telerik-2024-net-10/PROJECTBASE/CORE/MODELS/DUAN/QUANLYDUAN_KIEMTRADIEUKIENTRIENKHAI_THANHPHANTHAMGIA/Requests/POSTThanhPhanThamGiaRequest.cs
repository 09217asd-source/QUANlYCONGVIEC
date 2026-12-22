using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA.Requests
{
    public class POSTThanhPhanThamGiaRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đại diện đơn vị không được để trống")]
        public string DaiDienDonVi { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên đơn vị không được để trống")]
        public string TenDonVi { get; set; } = null!;

        /// <summary>
        /// 1: Ông, 2: Bà
        /// </summary>
        public int CachGoi { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Họ tên không được để trống")]
        public string HoVaTen { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Chức vụ không được để trống")]
        public string ChucVu { get; set; } = null!;

        public int SapXep { get; set; } = 0;
    }

    public class POSTThanhPhanThamGiaRequestValidator : AbstractValidator<POSTThanhPhanThamGiaRequest>
    {
        public POSTThanhPhanThamGiaRequestValidator()
        {
            RuleFor(x => x.DuAnId)
                .NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.DaiDienDonVi)
                .NotEmpty().WithMessage("Đại diện đơn vị không được để trống");
            RuleFor(x => x.TenDonVi)
                .NotEmpty().WithMessage("Tên đơn vị không được để trống");
            RuleFor(x => x.HoVaTen)
                .NotEmpty().WithMessage("Họ tên không được để trống");
            RuleFor(x => x.ChucVu)
                .NotEmpty().WithMessage("Chức vụ không được để trống");
        }
    }
}
