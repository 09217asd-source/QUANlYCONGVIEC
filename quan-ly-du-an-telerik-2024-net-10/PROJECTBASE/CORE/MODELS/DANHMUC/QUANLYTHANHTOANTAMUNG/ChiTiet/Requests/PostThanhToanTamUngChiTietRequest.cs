using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests
{
    public class PostThanhToanTamUngChiTietRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid? QuanLyThanhToanTamUngId { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị tính bắt buộc nhập")]
        public string? DonViTinh { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Số lượng bắt buộc nhập")]
        public int? SoLan { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá bắt buộc nhập")]
        public double? DonGia { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Thành tiền bắt buộc nhập")]
        public double? ThanhTien { get; set; }
        public string? GhiChu { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Nội dung bắt buộc nhập")]
        public string? NoiDung { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
    }

    public class PostThanhToanTamUngChiTietRequestValidator : AbstractValidator<PostThanhToanTamUngChiTietRequest>
    {
        public PostThanhToanTamUngChiTietRequestValidator()
        {
            RuleFor(x => x.DonViTinh).NotEmpty().WithMessage("Đơn vị tính bắt buộc nhập");
            RuleFor(x => x.SoLan).NotEmpty().WithMessage("Số lượng bắt buộc nhập");
            RuleFor(x => x.DonGia).NotEmpty().WithMessage("Đơn giá bắt buộc nhập");
            RuleFor(x => x.ThanhTien).NotEmpty().WithMessage("Thành tiền bắt buộc nhập");
            RuleFor(x => x.NoiDung).NotEmpty().WithMessage("Nội dung bắt buộc nhập");
            RuleFor(x => x.QuanLyThanhToanTamUngId).NotEmpty().WithMessage("Thanh toán tạm ứng không được để trống");
        }
    }
}
