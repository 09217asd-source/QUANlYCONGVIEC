using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.HETHONG.CAIDATBAOMAT.Requests
{
    public class PostCaiDatBaoMatRequest : BaseRequest
    {
        [Required(ErrorMessage = "Nội dung độ dài mật khẩu không được rỗng", AllowEmptyStrings = false)]
        public int? Password_MinLength { get; set; }
        public bool? Password_HasUpperChar { get; set; }
        public bool? Password_HasSpecialChar { get; set; }
        public bool? Password_HasNumberChar { get; set; }
        [Required(ErrorMessage = "Nội dung thời gian đổi mật khẩu không được rỗng", AllowEmptyStrings = false)]
        public int? Password_TimeChange { get; set; }
        [Required(ErrorMessage = "Nội dung số lượng đăng nhập lỗi không được rỗng", AllowEmptyStrings = false)]
        public int? Login_TimeFail { get; set; }
        [Required(ErrorMessage = "Nội dung thời gian chờ phiên làm việc không được rỗng", AllowEmptyStrings = false)]
        public int? TimeOutSession { get; set; }
        [Required(ErrorMessage = "Nội dung sao lưu dữ liệu không được rỗng", AllowEmptyStrings = false)]
        public int? BackupTime { get; set; }
        [Required(ErrorMessage = "Nội dung đường dẫn sao lưu không được rỗng", AllowEmptyStrings = false)]
        public string? BackupPath { get; set; }
        [Required(ErrorMessage = "Nội dung lưu nhật ký không được rỗng", AllowEmptyStrings = false)]
        public int? LogTime { get; set; }
    }
    public class PostCaiDatBaoMatRequestValidator : AbstractValidator<PostCaiDatBaoMatRequest>
    {
        public PostCaiDatBaoMatRequestValidator()
        {
            RuleFor(r => r.Password_MinLength).NotNull().WithMessage("Nội dung độ dài mật khẩu không được rỗng");
            RuleFor(r => r.Password_TimeChange).NotNull().WithMessage("Nội dung thời gian đổi mật khẩu không được rỗng");
            RuleFor(r => r.Login_TimeFail).NotNull().WithMessage("Nội dung số lượng đăng nhập lỗi không được rỗng");
            RuleFor(r => r.TimeOutSession).NotNull().WithMessage("Nội dung thời gian chờ phiên làm việc không được rỗng");
            RuleFor(r => r.BackupTime).NotNull().WithMessage("Nội dung sao lưu dữ liệu không được rỗng");
            RuleFor(r => r.BackupPath).NotEmpty().WithMessage("Nội dung đường dẫn sao lưu không được rỗng");
            RuleFor(r => r.LogTime).NotNull().WithMessage("Nội dung lưu nhật ký không được rỗng");
        }
    }
}
