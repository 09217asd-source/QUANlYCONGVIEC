using FluentValidation;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PCKHAC.Requests
{
    public class PostPhuCapKhacRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn loại phụ cấp")]
        public Guid LoaiPhuCapId { get; set; }

        [Required(ErrorMessage = "Nội dung phụ cấp không được để trống")]
        public string NoiDung { get; set; } = string.Empty;

        public long IsDinhKy { get; set; } = 0;

        public DateTime? NgayThucHien { get; set; }

        public DateTime? TuNgay { get; set; }

        public DateTime? DenNgay { get; set; }

        public double ThanhTien { get; set; }

        public string? GhiChu { get; set; }

        public List<PostPhuCapKhacChiTietRequest>? ChiTiets { get; set; }
    }

    public class PostPhuCapKhacRequestValidator : AbstractValidator<PostPhuCapKhacRequest>
    {
        public PostPhuCapKhacRequestValidator()
        {
            RuleFor(x => x.NoiDung).NotEmpty().WithMessage("Nội dung phụ cấp không được để trống");
        }
    }
}
