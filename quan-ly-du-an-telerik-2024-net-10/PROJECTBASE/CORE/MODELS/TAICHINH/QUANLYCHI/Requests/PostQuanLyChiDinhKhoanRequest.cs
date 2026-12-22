using FluentValidation;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUANLYCHI.Requests
{
    public class PostQuanLyChiDinhKhoanRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid PhieuChiId { get; set; }
        public int STT { get; set; }

        [Required(ErrorMessage = "Tài khoản Nợ không được để trống")]
        public Guid TaiKhoanNoId { get; set; }
        public string? TaiKhoanNo { get; set; }
        public string? TenTaiKhoanNo { get; set; }

        [Required(ErrorMessage = "Tài khoản Có không được để trống")]
        public Guid TaiKhoanCoId { get; set; }
        public string? TaiKhoanCo { get; set; }
        public string? TenTaiKhoanCo { get; set; }

        public double SoTien { get; set; }
        public string? DienGiai { get; set; }
    }

    public class PostQuanLyChiDinhKhoanRequestValidator : AbstractValidator<PostQuanLyChiDinhKhoanRequest>
    {
        public PostQuanLyChiDinhKhoanRequestValidator()
        {
            RuleFor(r => r.TaiKhoanNoId).NotEmpty().WithMessage("Tài khoản Nợ không được để trống");
            RuleFor(r => r.TaiKhoanCoId).NotEmpty().WithMessage("Tài khoản Có không được để trống");
        }
    }
}
