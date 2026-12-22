using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Requests
{
    public class POSTQuyTrinhXuLyPhieuTaiChinhRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Loại phiếu tài chính không được để trống")]
        public int LoaiPhieuTaiChinhId { get; set; }
    }

    public class POSTQuyTrinhXuLyPhieuTaiChinhRequestValidator : AbstractValidator<POSTQuyTrinhXuLyPhieuTaiChinhRequest>
    {
        public POSTQuyTrinhXuLyPhieuTaiChinhRequestValidator()
        {
            RuleFor(x => x.LoaiPhieuTaiChinhId).NotEmpty().WithMessage("Loại phiếu tài chính không được để trống");
        }
    }
}
