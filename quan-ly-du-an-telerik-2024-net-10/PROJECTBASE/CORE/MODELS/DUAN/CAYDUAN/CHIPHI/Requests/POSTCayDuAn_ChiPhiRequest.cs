using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.CAYDUAN.CHIPHI.Requests
{
    public class POSTCayDuAn_ChiPhiRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Loại chi phí không được để trống")]
        public Guid LoaiChiPhiId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá thực tế không được để trống")]
        public double DonGiaThucTe { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Số lượng không được để trống")]
        public double SoLuong { get; set; }

        public double? ThanhTien { get; set; }

        public string? GhiChu { get; set; }

        public string? TepDinhKemIDs { get; set; }

        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }

        public bool IsTepDinhKem { get; set; } = false;
    }

    public class POSTCayDuAn_ChiPhiRequestValidator : AbstractValidator<POSTCayDuAn_ChiPhiRequest>
    {
        public POSTCayDuAn_ChiPhiRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.LoaiChiPhiId).NotEmpty().WithMessage("Loại chi phí không được để trống");
            RuleFor(x => x.DonGiaThucTe).GreaterThan(0).WithMessage("Đơn giá thực tế phải lớn hơn 0");
            RuleFor(x => x.SoLuong).GreaterThan(0).WithMessage("Số lượng phải lớn hơn 0");
        }
    }
}
