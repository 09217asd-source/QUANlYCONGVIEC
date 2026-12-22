using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Requests
{
    public class POSTKeHoachXayDungRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Giai đoạn không được để trống")]
        public Guid GiaiDoanId { get; set; }

        public string STT { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Công việc không được để trống")]
        public string TenCongViec { get; set; } = null!;
    }

    public class POSTKeHoachXayDungRequestValidator : AbstractValidator<POSTKeHoachXayDungRequest>
    {
        public POSTKeHoachXayDungRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.GiaiDoanId).NotEmpty().WithMessage("Giai đoạn không được để trống");
            RuleFor(x => x.TenCongViec).NotEmpty().WithMessage("Tên công việc không được để trống");
        }
    }
}
