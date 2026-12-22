using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Requests
{
    public class POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Quyết định, nghị định không được để trống")]
        public string QuyetDinhNghiDinh { get; set; } = null!;
    }

    public class POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhRequestValidator : AbstractValidator<POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhRequest>
    {
        public POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.QuyetDinhNghiDinh).NotEmpty().WithMessage("Quyết định, nghị định không được để trống");
        }
    }
}
