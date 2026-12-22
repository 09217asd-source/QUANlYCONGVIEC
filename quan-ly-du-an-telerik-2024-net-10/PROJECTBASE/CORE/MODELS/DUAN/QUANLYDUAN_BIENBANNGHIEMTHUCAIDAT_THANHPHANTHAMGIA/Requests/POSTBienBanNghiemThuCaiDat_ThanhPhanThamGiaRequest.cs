using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Requests
{
    public class POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Vai trò không được để trống")]
        public string VaiTro { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid DonViId { get; set; }

        public int CachGoi { get; set; } = 0;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Họ và tên không được để trống")]
        public string HoVaTen { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Chức vụ không được để trống")]
        public Guid ChucVuId { get; set; }

        public int? SapXep { get; set; }
    }

    public class POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaRequestValidator : AbstractValidator<POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaRequest>
    {
        public POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.VaiTro).NotEmpty().WithMessage("Vai trò không được để trống");
            RuleFor(x => x.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
            RuleFor(x => x.HoVaTen).NotEmpty().WithMessage("Họ và tên không được để trống");
            RuleFor(x => x.ChucVuId).NotEmpty().WithMessage("Chức vụ không được để trống");
        }
    }

}
