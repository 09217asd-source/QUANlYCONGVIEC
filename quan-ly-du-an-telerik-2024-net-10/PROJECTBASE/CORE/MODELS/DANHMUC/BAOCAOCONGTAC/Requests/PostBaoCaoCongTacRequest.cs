using FluentValidation;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.BAOCAOCONGTAC.Requests
{
    public class PostBaoCaoCongTacRequest : BaseRequest
    {

       

        public DateTime ThoiGian { get; set; }

        public Guid? Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Nội dung không được để trống")]
        public string NoiDung { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Ghi chú không được để trống")]
        public string GhiChu { get; set; }
        public Guid? LienKetId { get; set; }  // Nếu có thể là null, dùng Guid?
        public string Reference { get; set; }
        public bool IsEdit { get; set; }


    }
    public class PostBaoCaoCongTacRequestValidator : AbstractValidator<PostBaoCaoCongTacRequest>
    {
        public PostBaoCaoCongTacRequestValidator()
        {
            RuleFor(r => r.NoiDung)
                .NotEmpty().WithMessage("Nội dung không được để trống");
            RuleFor(r => r.GhiChu)
                .NotEmpty().WithMessage("Ghi chú không được để trống");
        }
}

    }