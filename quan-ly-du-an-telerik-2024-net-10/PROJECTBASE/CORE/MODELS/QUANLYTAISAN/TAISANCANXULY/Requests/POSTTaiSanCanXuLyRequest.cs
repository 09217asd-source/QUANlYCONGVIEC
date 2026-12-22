using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYTAISAN.TAISANCANXULY.Requests
{
    public class POSTTaiSanCanXuLyRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tài sản không được để trống")]
        public Guid TaiSanId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Loại xử lý không được để trống")]
        public Guid LoaiXuLyId { get; set; }

        public string? LyDo { get; set; }

        public string? DeXuat { get; set; }

        /// <summary>
        /// 1 - Chờ xử lý, 2 - Đang xử lý, 3 - Đã xử lý
        /// </summary>
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tình trạng không được để trống")]
        public int TinhTrangId { get; set; }

        public DateTime? NgayXuLy { get; set; }

        public string? GhiChu { get; set; }

        public string? TepDinhKemIDs { get; set; }

        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    }

    public class POSTTaiSanCanXuLyRequestValidator : AbstractValidator<POSTTaiSanCanXuLyRequest>
    {
        public POSTTaiSanCanXuLyRequestValidator()
        {
            RuleFor(x => x.TaiSanId).NotEmpty().WithMessage("Tài sản không được để trống");
            RuleFor(x => x.LoaiXuLyId).NotEmpty().WithMessage("Loại xử lý không được để trống");
            RuleFor(x => x.TinhTrangId).NotEmpty().WithMessage("Tình trạng không được để trống");
        }
    }
}
