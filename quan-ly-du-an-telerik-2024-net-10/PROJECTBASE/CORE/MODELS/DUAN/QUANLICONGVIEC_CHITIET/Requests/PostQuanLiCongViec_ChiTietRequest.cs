using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests
{
    public class PostQuanLiCongViec_ChiTietRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên công việc bắt buộc nhập")]
        [UIHint("TextArea")]
        public string? TenCongViecCon { get; set; }
        [UIHint("Number")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Số giờ công không được để trống")]
        public Double? SoGioCong { get; set; }
        [DataType(DataType.Date)]
        [Required(ErrorMessage = "Ngày hoàn thành không được rỗng")]
        public DateTime? NgayHoanThanh { get; set; }
        public int? TrangThaiId { get; set; }
        [UIHint("ClientTrangThaiCongViec")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Trạng thái bắt buộc chọn")]
        public MODELCombobox? ClientTrangThaiCongViec { get; set; } = new MODELCombobox();
        public Guid? CongViecId { get; set; }
        public bool IsOT { get; set; }
        public string? LyDoOT { get; set; }
        public double? Weight { get; set; }

        public int? ReturnCount { get; set; }

        public int? Priority { get; set; }

        public bool? BlockedFlag { get; set; }

        /// <summary>15/12/2026: false = dòng cũ không sửa trong popup → máy chủ giữ nguyên; null = màn cũ không gửi → ghi như trước.</summary>
        public bool? DaSua { get; set; }

        public string? BtnDuyet { get; set; }
        public string? BtnTuChoi { get; set; }
        public string? BtnEdit { get; set; }
        public string? ActionHtml { get; set; }
        public string? TenCongViec { get; set; }
        public string? GhiChu { get; set; }

        public decimal? LAT { get; set; }
        public decimal? LON { get; set; }
    }
    public class PostQuanLiCongViec_ChiTietRequestValidator : AbstractValidator<PostQuanLiCongViec_ChiTietRequest>
    {
        public PostQuanLiCongViec_ChiTietRequestValidator()
        {
            RuleFor(r => r.TenCongViecCon)
                .NotEmpty().WithMessage("Tên công việc không được rỗng.");

            RuleFor(r => r.NgayHoanThanh)
                .NotNull().WithMessage("Ngày hoàn thành không được rỗng.");
            //.GreaterThanOrEqualTo(DateTime.Today).WithMessage("Ngày hoàn thành không thể là ngày trong quá khứ.");

            RuleFor(r => r.SoGioCong)
                .NotNull().WithMessage("Số giờ công không được để trống.")
                .GreaterThan(0).WithMessage("Số giờ công phải lớn hơn 0.");
            //.LessThanOrEqualTo(24).WithMessage("Số giờ công không thể lớn hơn 24 giờ trong một ngày.");
            RuleFor(r => r.CongViecId).NotEmpty().WithMessage("Công việc chính không được rỗng");

            When(r => r.IsOT, () =>
            {
                RuleFor(r => r.LyDoOT)
                    .NotEmpty().WithMessage("Lý do OT không được rỗng khi chọn OT.");
            });
        }
    }
}
