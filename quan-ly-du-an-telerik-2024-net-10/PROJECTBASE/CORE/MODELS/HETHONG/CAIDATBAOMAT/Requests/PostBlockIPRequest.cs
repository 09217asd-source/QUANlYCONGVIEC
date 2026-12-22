using FluentValidation;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.HETHONG.CAIDATBAOMAT.Requests
{
    public class PostBlockIPRequest : BaseRequest
    {
        public Guid? Id { get; set; }
        [Required(ErrorMessage = "IP, Domain không được rỗng", AllowEmptyStrings = false)]
        public string? Ip { get; set; }
    }
    public class PostBlockIPRequestValidator : AbstractValidator<PostBlockIPRequest>
    {
        public PostBlockIPRequestValidator()
        {
            RuleFor(r => r.Ip).NotEmpty().WithMessage("IP, Domain không được rỗng");
        }
    }
}
