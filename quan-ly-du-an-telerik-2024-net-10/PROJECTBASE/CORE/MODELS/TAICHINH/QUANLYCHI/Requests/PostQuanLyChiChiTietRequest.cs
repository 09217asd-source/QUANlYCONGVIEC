using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUANLYCHI.Requests
{
    public class PostQuanLyChiChiTietRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid PhieuChiId { get; set; }
        public int? STT { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Nội dung chi phí không được để trống")]
        public string? NoiDungChiPhi { get; set; }
        public string? DonViTinh { get; set; }
        public double? KhoiLuong { get; set; }
        public double? DonGia { get; set; }
        public decimal? SoTien { get; set; } // Thành tiền
        public double? PhanTramThueVAT { get; set; }
        public double? TienThueVAT { get; set; }
        public double? ThanhTienSauThue { get; set; }
        public string? GhiChu { get; set; }

        // Các trường cũ
        public int? ClientPhuongThucThanhToan { get; set; }
        public string? TaiKhoanNganHang { get; set; }
        public Guid? NganHangId { get; set; }
    }

    public class PostQuanLyChiChiTietRequestValidator : AbstractValidator<PostQuanLyChiChiTietRequest>
    {
        public PostQuanLyChiChiTietRequestValidator()
        {
            RuleFor(r => r.NoiDungChiPhi).NotEmpty().WithMessage("Nội dung chi phí không được để trống");
        }
    }
}
