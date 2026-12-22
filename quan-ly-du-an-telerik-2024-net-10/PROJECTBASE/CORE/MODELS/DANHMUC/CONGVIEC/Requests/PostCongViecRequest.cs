using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.CONGVIEC.Requests
{
    public class PostCongViecRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã công việc không được để trống")]
        public string Ma { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên công việc không được để trống")]
        public string TenGoi { get; set; } = null!;

        public string? DinhMuc { get; set; }

        public int? DonVi { get; set; }

        public double? MucCongMin { get; set; }

        public double? MucCongMinCN { get; set; }

        public string? YeuCauSp { get; set; }

        public double? DinhMucSaiSot { get; set; }

        public double? Theo01h { get; set; }

        /// <summary>
        /// 1: Theo ngày 2: sản lượng
        /// </summary>
        public int? LoaiChamCongId { get; set; }
    }

    public class PostCongViecRequestValidator : AbstractValidator<PostCongViecRequest>
    {
        public PostCongViecRequestValidator()
        {
            RuleFor(x => x.Ma).NotEmpty().WithMessage("Mã công việc không được để trống");
            RuleFor(x => x.TenGoi).NotEmpty().WithMessage("Tên công việc không được để trống");
        }
    }
}
