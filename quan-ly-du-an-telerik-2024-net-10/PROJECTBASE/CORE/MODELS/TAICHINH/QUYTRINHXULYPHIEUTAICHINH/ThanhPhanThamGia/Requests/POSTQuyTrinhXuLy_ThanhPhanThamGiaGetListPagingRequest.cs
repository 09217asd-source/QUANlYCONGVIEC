using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.ThanhPhanThamGia.Requests
{
    public class POSTQuyTrinhXuLy_ThanhPhanThamGiaGetListPagingRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Quy trình không được để trống")]
        public Guid QuyTrinhId { get; set; }
    }

    public class POSTQuyTrinhXuLy_ThanhPhanThamGiaGetListPagingRequestValidator : AbstractValidator<POSTQuyTrinhXuLy_ThanhPhanThamGiaGetListPagingRequest>
    {
        public POSTQuyTrinhXuLy_ThanhPhanThamGiaGetListPagingRequestValidator()
        {
            RuleFor(x => x.QuyTrinhId).NotEmpty().WithMessage("Quy trình không được để trống");
        }
    }
}
