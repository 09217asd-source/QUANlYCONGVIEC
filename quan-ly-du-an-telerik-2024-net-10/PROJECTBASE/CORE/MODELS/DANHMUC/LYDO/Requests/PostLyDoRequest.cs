using FluentValidation;
using MODELS.DANHMUC.LOAIHOSO.Requests;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LYDO.Requests
{
    public class PostLyDoRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã lý do không được rỗng")]
        public string Ma { get; set; } = null!;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên lý do không được rỗng")]
        public string TenGoi { get; set; } = null!;
        public Guid? LoaiTaiChinhId { get; set; }
    }
    public class PostLyDoRequestValidator : AbstractValidator<PostLyDoRequest>
    {
        public PostLyDoRequestValidator()
        {
            RuleFor(r => r.Ma).NotEmpty().WithMessage("Mã không được rỗng");
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên gọi không được rỗng");
        }
    }
}
