using FluentValidation;
using MODELS.DANHMUC.HANGSANXUAT.Requests;
using System.ComponentModel.DataAnnotations;


namespace MODELS.DANHMUC.NHACUNGCAP.Request
{
    public class PostNhaCungCapRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(ErrorMessage = "Vui lòng nhập mã nhà cung cấp")]
        public string Ma { get; set; } = null!;
        [Required(ErrorMessage = "Vui lòng nhập tên nhà cung cấp")]
        public string? TenGoi { get; set; }

        public string? ViTri { get; set; }
        public string? SoDienThoai { get; set; }

        public string? TenNguoiLienHe { get; set; }
        [RegularExpression("(\\.?[a-z0-9]){5,}", ErrorMessage = "Vui lòng nhập đúng định dạng địa chỉ trang web")]

        public string? Web { get; set; }

        public string? DiaChi { get; set; }

        public string? GhiChu { get; set; }

        public string? MaSoThue { get; set; }
    }
    public class PostLoaiTaiKhoanRequestValidator : AbstractValidator<PostHangSanXuatRequest>
    {
        public PostLoaiTaiKhoanRequestValidator()
        {
            RuleFor(r => r.Ma).NotEmpty().WithMessage("Mã không được rỗng");
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên gọi không được rỗng");
        }
    }
}

