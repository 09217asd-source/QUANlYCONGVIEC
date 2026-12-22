using FluentValidation;

namespace MODELS.DANHMUC.KEHOACHMAU_CHITIET.Requests
{
    public class GetAllKEHOACHMAU_CHITIETRequest : GetAllRequest
    {
        public Guid? KeHoachMauId { get; set; }
    }

    public class GetAllKEHOACHMAU_CHITIETRequestValidator : AbstractValidator<GetAllKEHOACHMAU_CHITIETRequest>
    {
        public GetAllKEHOACHMAU_CHITIETRequestValidator()
        {
			
        }
    }
}