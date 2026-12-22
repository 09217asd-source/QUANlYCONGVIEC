using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYBANHANG.BANHANG.Requests
{
    public class PostBanHangRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Ngày bán không được để trống")]
        public DateTime? NgayBan { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Người bán không được để trống")]
        public string NguoiBan { get; set; } = null!;
        public double TongTien { get; set; }

        public double TongTienSo { get; set; }
        public double TongLoiNhuan { get; set; }
        public string? TongTienBangChu { get; set; }
        public string? TongLoiNhuanBanChu { get; set; }

        public DateTime NgayTao { get; set; }
        public List<PostBanHang_ChiTietRequest> ListChiTiet { get; set; } = new List<PostBanHang_ChiTietRequest>();
    }

    public class PostBanHangRequestValidator : AbstractValidator<PostBanHangRequest>
    {
        public PostBanHangRequestValidator()
        {
            RuleFor(x => x.NgayBan).NotEmpty().WithMessage("Ngày bán không được để trống");
            RuleFor(x => x.NguoiBan).NotEmpty().WithMessage("Người bán không được để trống");
        }
    }
}
