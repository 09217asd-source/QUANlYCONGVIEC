using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUANLYTHU.Requests;

public class PostQuanLyThuChiTietRequest : BaseRequest
{
    public Guid Id { get; set; }
    public Guid PhieuThuId { get; set; }
    public int? ClientPhuongThucThanhToan { get; set; }
    public string? TaiKhoanNganHang { get; set; }
    public Guid? NganHangId { get; set; }
    [Required(ErrorMessage = "Số tiền bắt buộc nhập")]
    [UIHint("Number")]
    public decimal SoTien { get; set; }
    public string? GhiChu { get; set; }

    public int? STT { get; set; }
    public string? DienGiai { get; set; }
    public Guid? TKNoId { get; set; }
    public string? TKNo { get; set; }
    [UIHint("ClientTaiKhoanKeToan")]
    [Required(ErrorMessage = "TK nợ không được để trống")]
    public MODELCombobox? ClientTKNo { get; set; }
    public Guid? TKCoId { get; set; }
    public string? TKCo { get; set; }
    [UIHint("ClientTaiKhoanKeToan")]
    [Required(ErrorMessage = "TK có không được để trống")]
    public MODELCombobox? ClientTKCo { get; set; }
}

public class PostQuanLyThuChiTietRequestValidator : AbstractValidator<PostQuanLyThuChiTietRequest>
{
    public PostQuanLyThuChiTietRequestValidator()
    {
        RuleFor(r => r.TKNoId).NotEmpty().WithMessage("TK nợ không được để trống");
        RuleFor(r => r.TKCoId).NotEmpty().WithMessage("TK có không được để trống");
        RuleFor(r => r.SoTien).NotEmpty().WithMessage("Số tiền định khoản không được để trống");
    }
}
