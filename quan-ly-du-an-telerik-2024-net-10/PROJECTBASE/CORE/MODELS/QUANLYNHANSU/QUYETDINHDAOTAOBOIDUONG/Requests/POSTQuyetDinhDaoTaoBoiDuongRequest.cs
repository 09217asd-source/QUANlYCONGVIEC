using FluentValidation;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests
{
    public class POSTQuyetDinhDaoTaoBoiDuongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Số quyết định không được để trống")]
        public string? SoQuyetDinh { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Ngày quyết định không được để trống")]
        public DateTime? NgayQuyetDinh { get; set; }

        public string? NoiDaoTao { get; set; }

        public double? KinhPhi { get; set; }

        public int? SoNgay { get; set; }

        public int? LoaiKhoaHocId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Lớp đào tạo không được để trống")]
        public string? LopDaoTao { get; set; }

        public DateTime? TuNgay { get; set; }

        public DateTime? DenNgay { get; set; }
        public string? HinhThuc { get; set; }
        public int? HinhThucId { get; set; }
        public string? VanBangChungChi { get; set; }
        public string? GhiChu { get; set; }
        public List<Guid>? listNhanSuId { get; set; } = new List<Guid>();
    }

    public class POSTQuyetDinhDaoTaoBoiDuongRequestValidator : AbstractValidator<POSTQuyetDinhDaoTaoBoiDuongRequest>
    {
        public POSTQuyetDinhDaoTaoBoiDuongRequestValidator()
        {
            RuleFor(r => r.SoQuyetDinh).NotEmpty().WithMessage("Số quyết định không được rỗng");
            RuleFor(r => r.NgayQuyetDinh).NotEmpty().WithMessage("Ngày quyết định không được rỗng");
            RuleFor(r => r.LopDaoTao).NotEmpty().WithMessage("Lớp đào tạo không được rỗng");
        }
    }
}
