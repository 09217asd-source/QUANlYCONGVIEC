using FluentValidation;
using System;

namespace MODELS.DUAN.ChiPhiDuAn.Requests
{
    public class GetListTuChiRequest : GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
    }

    public class GetListTuChiRequestValidator : AbstractValidator<GetListTuChiRequest>
    {
        public GetListTuChiRequestValidator()
        {
            RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
