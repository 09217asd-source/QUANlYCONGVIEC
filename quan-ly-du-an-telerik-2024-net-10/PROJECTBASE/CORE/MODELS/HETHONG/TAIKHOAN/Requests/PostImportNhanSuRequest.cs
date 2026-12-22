using FluentValidation;
using Microsoft.AspNetCore.Http;

namespace MODELS.HETHONG.TAIKHOAN.Requests
{
    public class TaiKhoanImportResultDto
    {
        public string MaNV { get; set; }
        public string HoTen { get; set; }
        public string UserName { get; set; }
        public string Password { get; set; }
    }

    public class PostImportNhanSuRequest
    {
        public IFormFile File { get; set; }

        public Guid? VaiTroId { get; set; }

        public Guid? DonViId { get; set; }

        public Guid? PhongBanId { get; set; }

        public bool IsTaoTaiKhoan { get; set; } = false;
    }

    public class PostImportNhanSuRequestValidator : AbstractValidator<PostImportNhanSuRequest>
    {
        public PostImportNhanSuRequestValidator()
        {
            RuleFor(r => r.DonViId)
                .NotEmpty().WithMessage("Vui lòng chọn đơn vị")
                .Must(id => id.HasValue && id.Value != Guid.Empty).WithMessage("Vui lòng chọn đơn vị");

            RuleFor(r => r.PhongBanId)
                .NotEmpty().WithMessage("Vui lòng chọn phòng ban")
                .Must(id => id.HasValue && id.Value != Guid.Empty).WithMessage("Vui lòng chọn phòng ban");

            // 07/12/2026: tạo tài khoản khi nhập file mà để trống vai trò → BE dùng «Nhân viên (cơ bản)»

            RuleFor(r => r.File)
                .NotNull().WithMessage("Vui lòng chọn file Excel");
        }
    }
}
