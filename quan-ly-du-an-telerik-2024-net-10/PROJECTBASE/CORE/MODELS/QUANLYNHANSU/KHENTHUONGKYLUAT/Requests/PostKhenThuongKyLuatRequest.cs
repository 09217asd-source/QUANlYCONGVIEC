using FluentValidation;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Requests
{
    public class PostKhenThuongKyLuatRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Vui lòng chọn ít nhất một nhân sự")]
        public string NhanSuId { get; set; } = string.Empty;

        public List<Guid>? listNhanSuId { get; set; } = new List<Guid>();

        /// <summary>
        /// 0: Khen thưởng, 1: Kỷ luật
        /// </summary>
        [Required(ErrorMessage = "Vui lòng chọn loại quyết định")]
        public int LoaiQuyetDinhId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Số quyết định không được để trống")]
        public string SoQuyetDinh { get; set; } = string.Empty;

        [Required(ErrorMessage = "Ngày quyết định không được để trống")]
        public DateTime NgayQuyetDinh { get; set; } = DateTime.Now;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Người ký không được để trống")]
        public string NguoiKy { get; set; } = string.Empty;

        public Guid? ChucVuNguoiKyId { get; set; }
        public string? CanCuPhapLy { get; set; }

        // Khen thưởng
        public string? LyDoKhenThuong { get; set; }
        public string? ThanhTichDatDuoc { get; set; }
        public Guid? HinhThucId { get; set; }
        public Guid? DanhHieuId { get; set; }
        public DateTime? NgayKhenThuong { get; set; }
        public double? NguonKinhPhi { get; set; }

        // Kỷ luật
        public string? HanhViViPham { get; set; }
        /// <summary>
        /// 0: Thấp, 1: Trung bình, 2: Cao
        /// </summary>
        public int? MucDoViPhamId { get; set; }
        public string? HinhThucKyLuat { get; set; }
        public DateTime? THKyLuat_TuNgay { get; set; }
        public DateTime? THKyLuat_DenNgay { get; set; }
        public string? BienPhapKhacPhuc { get; set; }

        public string? NguonGoc { get; set; }
    }

    public class PostKhenThuongKyLuatRequestValidator : AbstractValidator<PostKhenThuongKyLuatRequest>
    {
        public PostKhenThuongKyLuatRequestValidator()
        {
            RuleFor(r => r.NhanSuId).NotEmpty().WithMessage("Vui lòng chọn ít nhất một nhân sự");
            RuleFor(r => r.SoQuyetDinh).NotEmpty().WithMessage("Số quyết định không được để trống");
            RuleFor(r => r.NguoiKy).NotEmpty().WithMessage("Người ký không được để trống");
            RuleFor(r => r.NgayQuyetDinh).NotEmpty().WithMessage("Ngày quyết định không được để trống");
        }
    }
}
