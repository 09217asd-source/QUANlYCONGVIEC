using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.LOAICONGVIEC.Requests
{
    public class PostLoaiCongViecRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã loại không được rỗng")]
        public string Ma { get; set; } = null!;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên loại tài chính không được rỗng")]
        public string TenGoi { get; set; } = null!;
    }
    public class PostLoaiCongViecRequestValidator : AbstractValidator<PostLoaiCongViecRequest>
    {
        public PostLoaiCongViecRequestValidator()
        {
            RuleFor(r => r.TenGoi)
                .MinimumLength(2).WithMessage("Tên loại ít nhất 5 kí tự");
        }
    }
}
