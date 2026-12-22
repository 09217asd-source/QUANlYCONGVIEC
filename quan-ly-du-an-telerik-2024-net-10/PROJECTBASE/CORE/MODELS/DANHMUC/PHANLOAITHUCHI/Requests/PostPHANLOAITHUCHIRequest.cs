using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.PHANLOAITHUCHI.Requests
{
    public class PostPHANLOAITHUCHIRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên phân loại không được rỗng")]
        public string TenGoi { get; set; } = null!;
    }
    public class PostPHANLOAITHUCHIRequestValidator : AbstractValidator<PostPHANLOAITHUCHIRequest>
    {
        public PostPHANLOAITHUCHIRequestValidator()
        {
			
        }
    }
}