using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Requests
{
    public class POSTChuyenGiaoTaiSanRequest : BaseRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Danh sách tài sản không được để trống")]
        public List<Guid> TaiSanIds { get; set; } = new List<Guid>();
        [Required(AllowEmptyStrings = false, ErrorMessage = "Người quản lý không được để trống")]
        public Guid NguoiQuanLyId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Ngày giao không được để trống")]
        public DateTime NgayGiao { get; set; } = DateTime.Now;
        public string? GhiChu { get; set; }
        public string? TaiSanIdsJSON { get; set; }
    }

    public class POSTChuyenGiaoTaiSanRequestValidator : AbstractValidator<POSTChuyenGiaoTaiSanRequest>
    {
        public POSTChuyenGiaoTaiSanRequestValidator()
        {
            RuleFor(x => x.NguoiQuanLyId).NotEmpty().WithMessage("Người quản lý không được để trống");
            RuleFor(x => x.TaiSanIds).NotEmpty().WithMessage("Danh sách tài sản không được để trống");
        }
    }
}
