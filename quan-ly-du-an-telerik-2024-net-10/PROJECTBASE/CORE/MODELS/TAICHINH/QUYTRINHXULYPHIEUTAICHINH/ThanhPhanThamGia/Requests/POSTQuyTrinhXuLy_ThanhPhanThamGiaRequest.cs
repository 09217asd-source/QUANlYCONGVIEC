using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.ThanhPhanThamGia.Requests
{
    public class POSTQuyTrinhXuLy_ThanhPhanThamGiaRequest : BaseRequest
    {
        public Guid? Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Quy trình không được để trống")]
        public Guid QuyTrinhId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Người dùng không được để trống")]
        public Guid UserId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Level không được để trống")]
        public int Level { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Vai trò không được để trống")]
        public int VaiTroId { get; set; }

        public bool IsDefaultTruongPhong { get; set; }
    }

    public class POSTQuyTrinhXuLy_ThanhPhanThamGiaRequestValidator : AbstractValidator<POSTQuyTrinhXuLy_ThanhPhanThamGiaRequest>
    {
        public POSTQuyTrinhXuLy_ThanhPhanThamGiaRequestValidator()
        {
            RuleFor(x => x.QuyTrinhId).NotEmpty().WithMessage("Quy trình không được để trống");
            RuleFor(x => x.UserId).NotEmpty().WithMessage("Người dùng không được để trống");
            RuleFor(x => x.Level).NotEmpty().WithMessage("Level không được để trống");
            RuleFor(x => x.VaiTroId).NotEmpty().WithMessage("Vai trò không được để trống");
        }
    }
}
