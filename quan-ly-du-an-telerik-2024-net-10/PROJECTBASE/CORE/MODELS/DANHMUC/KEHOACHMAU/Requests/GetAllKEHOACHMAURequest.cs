using FluentValidation;

namespace MODELS.DANHMUC.KEHOACHMAU.Requests
{
    public class GetAllKEHOACHMAURequest : GetAllRequest
    {
		
    }

    public class GetAllKEHOACHMAURequestValidator : AbstractValidator<GetAllKEHOACHMAURequest>
    {
        public GetAllKEHOACHMAURequestValidator()
        {
			
        }
    }
}
