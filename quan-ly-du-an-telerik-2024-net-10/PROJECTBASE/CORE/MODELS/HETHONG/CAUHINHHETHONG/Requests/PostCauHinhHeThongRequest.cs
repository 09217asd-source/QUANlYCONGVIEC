using FluentValidation;

namespace MODELS.HETHONG.CAUHINHHETHONG.Requests
{

    //View:
    //- CauHinhHeThong/PopupDetail.cshtml
    public class PostCauHinhHeThongRequest : BaseRequest
    {
        public string? Email { get; set; }
        public string? Password { get; set; }
        public string? Host { get; set; }
        public int? Port { get; set; }
        public int? NgayNhapViecToiDa { get; set; }
    }

    public class PostCauHinhHeThongRequestValidator : AbstractValidator<PostCauHinhHeThongRequest>
    {
        public PostCauHinhHeThongRequestValidator()
        {
            //RuleFor(x => x.Email).NotEmpty().WithMessage("Cách lưu tên vi bằng không được rỗng");
            //RuleFor(x => x.Password).NotEmpty().WithMessage("Thời gian bắt đầu làm việc không được rỗng");
            //RuleFor(x => x.Host).NotEmpty().WithMessage("Thời gian kết thúc làm việc không được rỗng");
            //RuleFor(x => x.Port).NotNull().WithMessage("Thời gian kết thúc làm việc không được rỗng");
        }
    }
}
