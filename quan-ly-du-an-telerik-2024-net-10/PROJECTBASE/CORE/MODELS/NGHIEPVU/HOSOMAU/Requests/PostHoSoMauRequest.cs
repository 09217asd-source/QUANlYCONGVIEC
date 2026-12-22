using FluentValidation;
using MODELS.BASE;
using MODELS.DUAN.HOSODUAN.Requests;
using MODELS.NGHIEPVU.HOSOMAU.Dtos;

namespace MODELS.NGHIEPVU.HOSOMAU.Requests;
public class PostHoSoMauRequest : BaseRequest
{
    public Guid Id { get; set; }
    public Guid LoaiHoSoId { get; set; }

    public List<MODELHoSoMau_BieuMau> ListTepDinhKem { get; set; } = [];
    public string? FolderTemp { get; set; }
    public string? TepDinhKemIDs { get; set; }
    public bool IsTepDinhKem { get; set; } = false;
}
public class PostHoSoMauRequestValidator : AbstractValidator<PostHoSoMauRequest>
{
    public PostHoSoMauRequestValidator()
    {
        RuleFor(r => r.LoaiHoSoId).NotEmpty().WithMessage("Loại hồ sơ không được rỗng");
    }
}
