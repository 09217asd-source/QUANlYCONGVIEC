using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Requests
{
    public class PostDeNghiThanhToanChiTietRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid? QuanLyDeNghiThanhToanId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị tính bắt buộc nhập")]
        public string? DonViTinh { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Số lượng bắt buộc nhập")]
        public int? SoLuong { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá bắt buộc nhập")]
        public double? DonGia { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Thành tiền bắt buộc nhập")]
        public double? ThanhTien { get; set; }

        public string? GhiChu { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Nội dung bắt buộc nhập")]
        public string? NoiDung { get; set; }

        public string? TepDinhKemIDs { get; set; }

        public List<MODELTepDinhKem> ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
    }

    public class PostDeNghiThanhToanChiTietRequestValidator : AbstractValidator<PostDeNghiThanhToanChiTietRequest>
    {
        public PostDeNghiThanhToanChiTietRequestValidator()
        {
            RuleFor(x => x.DonViTinh).NotEmpty().WithMessage("Đơn vị tính bắt buộc nhập");
            RuleFor(x => x.SoLuong).NotEmpty().WithMessage("Số lượng bắt buộc nhập");
            RuleFor(x => x.DonGia).NotEmpty().WithMessage("Đơn giá bắt buộc nhập");
            RuleFor(x => x.ThanhTien).NotEmpty().WithMessage("Thành tiền bắt buộc nhập");
            RuleFor(x => x.NoiDung).NotEmpty().WithMessage("Nội dung bắt buộc nhập");
        }
    }
}
