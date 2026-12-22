using FluentValidation;

namespace MODELS
{
    public class GetByIdRequest
    {
        public Guid? Id { get; set; }
        
    }
    public class GetByYearRequest
    {
        public int? Id { get; set; }

    }
    public class GetByThangYearRequest
    {
        public int? Thang { get; set; }
        public int? Year { get; set; }

    }
    public class GetByIdDeleteRequestValidator : AbstractValidator<GetByIdRequest>
    {
        public GetByIdDeleteRequestValidator()
        {
            RuleFor(r => r.Id).NotNull().WithMessage("Mã không được rỗng");
        }
    }
}
