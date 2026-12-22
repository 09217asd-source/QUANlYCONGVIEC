using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.LOAIHOPDONG.Requests
{
    public class PostLoaiHopDongRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã loại không được rỗng")]
        public string Ma { get; set; } = null!;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên loại tài chính không được rỗng")]
        public string TenGoi { get; set; } = null!;
    }
    public class PostLoaiHopDongRequestValidator : AbstractValidator<PostLoaiHopDongRequest>
    {
        public PostLoaiHopDongRequestValidator()
        {
            RuleFor(r => r.TenGoi)
                .MinimumLength(5).WithMessage("Tên loại ít nhất 5 kí tự");
        }
    }
}
