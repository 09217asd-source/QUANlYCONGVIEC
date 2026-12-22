using FluentValidation;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.PHANCONGDUAN.Request
{
    public class PostPhanCongDuAnRequest 
    {
        public Guid DuAnId { get; set; }

        public List<Guid>? PhanCongNhanSu { get; set; } = new List<Guid>();
    }

    public class PostPhanCongDuAnRequestValidator : AbstractValidator<PostPhanCongDuAnRequest>
    {
        public PostPhanCongDuAnRequestValidator()
        {
            RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
