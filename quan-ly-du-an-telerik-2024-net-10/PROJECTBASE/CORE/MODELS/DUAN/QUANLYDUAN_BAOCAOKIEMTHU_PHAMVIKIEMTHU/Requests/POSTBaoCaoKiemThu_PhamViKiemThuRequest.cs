using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Requests
{
    public class POSTBaoCaoKiemThu_PhamViKiemThuRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Nhóm yêu cầu kiểm thử không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Nhóm yêu cầu kiểm thử không được để trống")]
        public string NhomYeuCauKiemThu { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Yêu cầu cụ thể không được để trống")]
        public string YeuCauCuThe { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Phạm vi kiểm thử không được để trống")]
        public string PhamViKiemThu { get; set; } = null!;
    }

    public class POSTBaoCaoKiemThu_PhamViKiemThuRequestValidator : AbstractValidator<POSTBaoCaoKiemThu_PhamViKiemThuRequest>
    {
        public POSTBaoCaoKiemThu_PhamViKiemThuRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.NhomYeuCauKiemThu).NotEmpty().WithMessage("Nhóm yêu cầu kiểm thử không được để trống");
            RuleFor(x => x.YeuCauCuThe).NotEmpty().WithMessage("Yêu cầu cụ thể không được để trống");
            RuleFor(x => x.PhamViKiemThu).NotEmpty().WithMessage("Phạm vi kiểm thử không được để trống");
        }
    }
}
