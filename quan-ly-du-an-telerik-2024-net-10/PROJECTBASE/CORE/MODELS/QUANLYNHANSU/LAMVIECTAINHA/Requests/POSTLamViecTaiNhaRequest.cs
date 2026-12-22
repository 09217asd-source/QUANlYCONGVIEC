using FluentValidation;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.LAMVIECTAINHA.Requests
{
    public class POSTLamViecTaiNhaRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid UserId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian không được để trống")]
        public DateTime ThoiGian { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Lý do không được để trống")]
        public string LyDo { get; set; } = null!;

        public string? GhiChu { get; set; }

        /// <summary>
        /// 0: Chưa gửi, 1: Chờ duyệt, 2: Đã duyệt, 3: Không duyệt
        /// </summary>
        public int TrangThaiDuyetId { get; set; } = 0;

        public string? GhiChuDuyet { get; set; }

        public Guid? NguoiQuanLyId { get; set; }
        public MODELPhanQuyen? PhanQuyen { get; set; }
    }

    public class POSTLamViecTaiNhaRequestValidator : AbstractValidator<POSTLamViecTaiNhaRequest>
    {
        public POSTLamViecTaiNhaRequestValidator()
        {
            RuleFor(x => x.ThoiGian).NotEmpty().WithMessage("Thời gian không được để trống");
            RuleFor(x => x.LyDo).NotEmpty().WithMessage("Lý do không được để trống");
        }
    }
}