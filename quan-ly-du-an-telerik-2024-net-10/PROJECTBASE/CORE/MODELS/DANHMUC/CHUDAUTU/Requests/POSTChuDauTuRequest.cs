using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.CHUDAUTU.Requests
{
    public class POSTChuDauTuRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã tổ chức/đơn vị không được để trống")]
        public string MaToChuc { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên tổ chức/đơn vị không được để trống")]
        public string TenToChuc { get; set; } = null!;

        public string? MaSoThue { get; set; }

        public string? DiaChi { get; set; }

        [RegularExpression("[a-zA-Z0-9.*%±]+@[a-zA-Z0-9.-]+.[a-zA-Z]{2,}", ErrorMessage = "Email chưa đúng định dạng ,ví dụ: contact@ncc.vn")]
        public string? Email { get; set; }

        public string? SoTaiKhoan { get; set; }

        public Guid? NganHangId { get; set; }

        public string? NguoiLienHe { get; set; }

        [RegularExpression("^[Z0-9]{10}$", ErrorMessage = "Nhập 10 chữ (số),ví dụ : 024-3xxxxxxx")]
        public string? SoLienHe { get; set; }

        public Guid? TinhThanhId { get; set; }
    }

    public class POSTChuDauTuRequestValidator : AbstractValidator<POSTChuDauTuRequest>
    {
        public POSTChuDauTuRequestValidator()
        {
            RuleFor(x => x.MaToChuc).NotEmpty().WithMessage("Mã tổ chức/đơn vị không được để trống");
            RuleFor(x => x.TenToChuc).NotEmpty().WithMessage("Tên tổ chức/đơn vị không được để trống");
        }
    }
}
