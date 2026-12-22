using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PCXANGXE.Requests
{
    public class PostPhuCapXangXeChiTietRequest
    {
        public Guid Id { get; set; }
        public Guid PhuCapId { get; set; }

        public string? ChucDanhId { get; set; }

        [UIHint("ClientChucDanhMultiSelect")]
        public List<string> ChucDanhIds { get; set; } = new List<string>();

        public string? TenChucDanh { get; set; }

        [UIHint("ClientNumber")]
        public double PhuCap { get; set; }

        public bool IsDeleted { get; set; } = false;
    }

    public class PostPhuCapXangXeChiTietRequestValidator : AbstractValidator<PostPhuCapXangXeChiTietRequest>
    {
        public PostPhuCapXangXeChiTietRequestValidator()
        {
            RuleFor(x => x.PhuCap).GreaterThanOrEqualTo(0).WithMessage("Phụ cấp phải lớn hơn hoặc bằng 0");
        }
    }
}
