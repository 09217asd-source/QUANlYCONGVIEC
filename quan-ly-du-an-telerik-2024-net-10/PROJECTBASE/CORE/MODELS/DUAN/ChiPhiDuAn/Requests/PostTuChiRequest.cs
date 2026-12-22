using FluentValidation;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.ChiPhiDuAn.Requests
{
    public class PostTuChiRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn dự án")]
        public Guid DuAnId { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn người chi")]
        public Guid NguoiChiId { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn ngày chi")]
        public DateTime NgayChi { get; set; } = DateTime.Now;

        [Required(ErrorMessage = "Vui lòng nhập số tiền")]
        [Range(1, double.MaxValue, ErrorMessage = "Số tiền phải lớn hơn 0")]
        public double SoTien { get; set; }

        [Required(ErrorMessage = "Vui lòng nhập nội dung chi")]
        public string NoiDungChi { get; set; } = null!;

        public int? HinhThucThanhToan { get; set; } = 1;

        public string? GhiChu { get; set; }

        public string? TepDinhKemIDs { get; set; }

        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }

        public bool IsTepDinhKem { get; set; } = false;
    }

    public class PostTuChiRequestValidator : AbstractValidator<PostTuChiRequest>
    {
        public PostTuChiRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Vui lòng chọn dự án");
            RuleFor(x => x.NguoiChiId).NotEmpty().WithMessage("Vui lòng chọn người chi");
            RuleFor(x => x.SoTien).GreaterThan(0).WithMessage("Số tiền phải lớn hơn 0");
            RuleFor(x => x.NoiDungChi).NotEmpty().WithMessage("Vui lòng nhập nội dung chi");
        }
    }
}
