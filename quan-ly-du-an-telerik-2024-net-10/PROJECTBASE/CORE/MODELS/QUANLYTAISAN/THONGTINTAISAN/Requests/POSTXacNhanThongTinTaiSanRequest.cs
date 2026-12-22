using FluentValidation;

namespace MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests
{
    public class POSTXacNhanThongTinTaiSanRequest
    {
        public List<Guid> Ids { get; set; }
    }

    public class POSTXacNhanThongTinTaiSanRequestValidator : AbstractValidator<POSTXacNhanThongTinTaiSanRequest>
    {
        public POSTXacNhanThongTinTaiSanRequestValidator()
        {
            RuleFor(x => x.Ids)
                .NotEmpty()
                .WithMessage("Tài sản không được để trống");
        }
    }
}
