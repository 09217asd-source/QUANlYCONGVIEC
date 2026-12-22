using FluentValidation;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.ChiPhiDuAn.Requests
{
    public class GetListChiPhiDuAnRequest : GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
        public int? LoaiPhieu { get; set; }
    }

    public class GetListChiPhiDuAnRequestValidator : AbstractValidator<GetListChiPhiDuAnRequest>
    {
        public GetListChiPhiDuAnRequestValidator()
        {
            RuleFor(r => r.DuAnId).NotNull().WithMessage("Dự án không được để trống");
        }
    }
}
