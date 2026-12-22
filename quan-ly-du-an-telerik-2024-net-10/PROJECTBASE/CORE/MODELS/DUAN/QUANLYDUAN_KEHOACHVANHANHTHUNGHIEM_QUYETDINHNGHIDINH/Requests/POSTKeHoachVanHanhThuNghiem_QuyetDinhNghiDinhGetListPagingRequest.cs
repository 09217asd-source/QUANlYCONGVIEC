using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Requests
{
    public class POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhGetListPagingRequest : GetListPagingRequest
    {
        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; } = Guid.Empty;
    }

    public class POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhGetListPagingRequestValidator : AbstractValidator<POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhGetListPagingRequest>
    {
        public POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhGetListPagingRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
