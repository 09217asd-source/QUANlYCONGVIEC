using FluentValidation;
using MODELS.DANHMUC.CHUCVU.Requests;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LOAITAICHINH.Requests
{
    public class PostLoaiTaiChinhRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã loại không được rỗng")]
        public string Ma { get; set; } = null!;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên loại tài chính không được rỗng")]
        public string TenGoi { get; set; } = null!;
    }
    public class PostLoaiTaiChinhRequestValidator : AbstractValidator<PostLoaiTaiChinhRequest>
    {
        public PostLoaiTaiChinhRequestValidator()
        {
            RuleFor(r => r.TenGoi)
                .MinimumLength(5).WithMessage("Tên loại ít nhất 5 kí tự");
        }
    }
}
