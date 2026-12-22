using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYBANHANG.BANHANG.Requests
{
    public class PostBanHang_ChiTietRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid BanHangId { get; set; }
        public string? PhieuNhapId { get; set; }
        public string? DonGiaXuat { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Hàng hóa không được để trống")]
        public Guid HangHoaId { get; set; }
        [UIHint("ClientHangHoa")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên hàng hóa là bắt buộc")]
        public MODELCombobox? ClientHangHoa { get; set; } = new MODELCombobox();
        public string? HangHoaText { get; set; }
        public int? ClientSoLuongHangHoa { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Số lượng hàng hóa là bắt buộc")]
        public int SoLuong { get; set; }
        public double GiaVon { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá bán là bắt buộc")]
        public int? ClientDonGiaBan { get; set; }
        public int? ClientDonGiaXuat { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá bán không được để trống")]
        public double DonGiaBan { get; set; }
        public double ThanhTien { get; set; }
        public double LoiNhuan { get; set; }
        public int SoLuongCu { get; set; }
        public string? DonViTinh { get; set; } = null;
        public string? ChiTietSoLuong { get; set; }
    }

    public class PostBanHang_ChiTietRequestValidator : AbstractValidator<PostBanHang_ChiTietRequest>
    {
        public PostBanHang_ChiTietRequestValidator()
        {
            RuleFor(x => x.HangHoaId).NotEmpty().WithMessage("Hàng hóa không được để trống");
            RuleFor(x => x.SoLuong).GreaterThan(0).WithMessage("Số lượng hàng hóa phải lớn hơn 0");
            RuleFor(x => x.DonGiaBan).NotEmpty().WithMessage("Đơn giá bán không được để trống");
        }
    }
}
