using FluentValidation;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.ChiPhiDuAn.Requests
{
    public class PostChiPhiDuAnRequest
    {
        public Guid? DuAnId { get; set; }

        public double? GiaTriHopDong { get; set; }

        public double? TongDuToan { get; set; }

        public double? ChiPhiHoSo { get; set; }

        public double? ChiPhiTrienKhai { get; set; }

        public double? ChiPhiCode { get; set; }
    }

    public class PostChiPhiDuAnRequestValidator : AbstractValidator<PostChiPhiDuAnRequest>
    {
        public PostChiPhiDuAnRequestValidator()
        {
            RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
