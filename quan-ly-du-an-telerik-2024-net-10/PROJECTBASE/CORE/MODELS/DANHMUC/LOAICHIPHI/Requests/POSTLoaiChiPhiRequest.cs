using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.LOAICHIPHI.Requests
{
    public class POSTLoaiChiPhiRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã chi phí không được để trống")]
        public string MaChiPhi { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên gọi không được để trống")]
        public string TenGoi { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị tính không được để trống")]
        public string DonViTinh { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá không được để trống")]
        public double DonGia { get; set; }

        public string? GhiChu { get; set; }
    }

    public class POSTLoaiChiPhiRequestValidator : AbstractValidator<POSTLoaiChiPhiRequest>
    {
        public POSTLoaiChiPhiRequestValidator()
        {
            RuleFor(x => x.MaChiPhi).NotEmpty().WithMessage("Mã chi phí không được để trống");
            RuleFor(x => x.TenGoi).NotEmpty().WithMessage("Tên gọi không được để trống");
            RuleFor(x => x.DonViTinh).NotEmpty().WithMessage("Đơn vị tính không được để trống");
            RuleFor(x => x.DonGia).GreaterThan(0).WithMessage("Đơn giá phải lớn hơn 0");
        }
    }
}
