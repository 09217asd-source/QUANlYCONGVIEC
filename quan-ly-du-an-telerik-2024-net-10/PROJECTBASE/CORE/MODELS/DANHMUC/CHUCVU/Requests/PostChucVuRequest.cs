using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.CHUCVU.Requests
{
    public class PostChucVuRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã chức vụ không được rỗng")]
        public string MaChucVu { get; set; } = null!;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên chức vụ không được rỗng")]
        public string TenChucVu { get; set; } = null!;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Cấp độ không được để trống")]
        public int CapDo { get; set; } = 1;
        public bool? IsLeader { get; set; } = false;
        public Guid? ThangBangLuongVTVLId { get; set; } = Guid.Empty;
    }
    public class PostChucVuRequestValidator : AbstractValidator<PostChucVuRequest>
    {
        public PostChucVuRequestValidator()
        {
            RuleFor(r => r.TenChucVu)
                .MinimumLength(5).WithMessage("Tên chức vụ ít nhất 5 kí tự");
        }
    }
}
