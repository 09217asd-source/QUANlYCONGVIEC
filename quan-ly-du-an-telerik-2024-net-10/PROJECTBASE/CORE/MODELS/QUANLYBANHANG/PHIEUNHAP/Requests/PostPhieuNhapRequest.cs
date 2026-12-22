using FluentValidation;

namespace MODELS.QUANLYBANHANG.PHIEUNHAP.Requests
{
    public class PostPhieuNhapRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public DateTime? NgayNhap { get; set; }

        public string? NguoiNhap { get; set; } = null!;

        public double TongTien { get; set; }
        public string? TongTienBangChu { get; set; }

        public List<PostPhieuNhap_ChiTietRequest> ListChiTiet { get; set; } = new List<PostPhieuNhap_ChiTietRequest>();

    }
    public class PostPhieuNhapRequestValidator : AbstractValidator<PostPhieuNhapRequest>
    {
        public PostPhieuNhapRequestValidator()
        {
            RuleFor(r => r.NgayNhap).NotEmpty().WithMessage("Ngày nhập không được rỗng");
            RuleFor(r => r.NguoiNhap).NotEmpty().WithMessage("Người nhập không được rỗng");
        }
    }
}
