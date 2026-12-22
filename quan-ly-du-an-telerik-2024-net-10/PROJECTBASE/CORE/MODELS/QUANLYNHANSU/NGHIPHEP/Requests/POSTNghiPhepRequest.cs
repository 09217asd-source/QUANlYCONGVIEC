using FluentValidation;
using MODELS.QUANLYNHANSU.NGHIPHEP.Dtos;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.NGHIPHEP.Requests
{
    public class POSTNghiPhepRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid? UserId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Từ ngày không được để trống")]
        public DateTime TuNgay { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đến ngày không được để trống")]
        public DateTime DenNgay { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Lý do không được để trống")]
        public string LyDo { get; set; } = null!;

        public double? GioHuongLuong { get; set; } = 0;

        public double? GioKhongHuongLuong { get; set; } = 0;

        public string? GhiChu { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Loại phép không được để trống")]
        public Guid LoaiPhepId { get; set; }

        public Guid? NguoiQuanLyId { get; set; }

        /// <summary>
        /// 0: Chưa duyệt, 1: Đã duyệt, 2: Không duyệt
        /// </summary>
        public int? TrangThaiDuyetId { get; set; } = 0;

        public string? GhiChuDuyet { get; set; }

        public List<MODELThoiGianNghiConLai> ThoiGianNghiConLais { get; set; } = new List<MODELThoiGianNghiConLai>();
    }

    public class POSTNghiPhepRequestValidator : AbstractValidator<POSTNghiPhepRequest>
    {
        public POSTNghiPhepRequestValidator()
        {
            RuleFor(x => x.TuNgay).NotEmpty().WithMessage("Từ ngày không được để trống");
            RuleFor(x => x.DenNgay).NotEmpty().WithMessage("Đến ngày không được để trống");
            RuleFor(x => x.LyDo).NotEmpty().WithMessage("Lý do không được để trống");
            RuleFor(x => x.LoaiPhepId).NotEmpty().WithMessage("Loại phép không được để trống");
            RuleFor(x => x.DenNgay).GreaterThanOrEqualTo(x => x.TuNgay).WithMessage("Đến ngày phải lớn hơn hoặc bằng Từ ngày");
            RuleFor(x => x.GioHuongLuong + x.GioKhongHuongLuong)
                    .GreaterThan(0).WithMessage("Tổng giờ nghỉ phải lớn hơn 0");
        }
    }
}
