using FluentValidation;

namespace MODELS.DUAN.QUYTRINHDONG.Requests;

public class CapDuyetRequest
{
    public string Ten { get; set; } = "";
    public Guid NguoiId { get; set; }
}

public class PostQuyTrinhDongRequest
{
    public Guid DuAnId { get; set; }
    public Guid? LoaiCongViecId { get; set; }
    public Guid? GocId { get; set; }
    public string Ma { get; set; } = "";
    public string Ten { get; set; } = "";
    public DateTime HieuLuc { get; set; }
    public bool Khoa { get; set; }
    public bool TuChot { get; set; }
    public List<CapDuyetRequest> Cap { get; set; } = new();
    public string? LyDo { get; set; }
}

public class LenhQuyTrinhDongRequest
{
    public Guid Id { get; set; }
    public string? LyDo { get; set; }
}

public class PostQuyTrinhDongRequestValidator : AbstractValidator<PostQuyTrinhDongRequest>
{
    public PostQuyTrinhDongRequestValidator()
    {
        RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Chọn dự án.");
        RuleFor(x => x.Ma).NotEmpty().MaximumLength(80);
        RuleFor(x => x.Ten).NotEmpty().MaximumLength(250);
        RuleFor(x => x.LyDo).MaximumLength(1000);
        RuleFor(x => x.HieuLuc).NotEmpty();
        RuleFor(x => x.Cap).NotNull();
        RuleForEach(x => x.Cap).NotNull().ChildRules(c =>
        {
            c.RuleFor(x => x.Ten).NotEmpty().MaximumLength(150);
            c.RuleFor(x => x.NguoiId).NotEmpty();
        });
    }
}
