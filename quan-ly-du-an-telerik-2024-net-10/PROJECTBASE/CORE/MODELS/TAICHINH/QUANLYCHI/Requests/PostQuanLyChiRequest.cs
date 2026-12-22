using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUANLYCHI.Requests
{
    public class PostQuanLyChiRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(ErrorMessage = "Dự án không được để trống")]
        public Guid? DuAnId { get; set; }
        public int? PhuongThucThanhToan { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Số phiếu chi không được để trống")]
        public string? SoPhieu { get; set; }
        public Guid? NguoiNhanTienId { get; set; }
        public string? NguoiNhanTienText { get; set; }
        public Guid? ChungTuId { get; set; }
        public string? ChungTuText { get; set; }

        [Required(ErrorMessage = "Ngày hạch toán không được để trống")]
        public DateTime? NgayChungTu { get; set; }
        public decimal? TongTien { get; set; }
        public Guid? PhanLoaiThuChiId { get; set; }
        public string? PhanLoaiThuChiText { get; set; }
        public Guid? TaiKhoanChuyenId { get; set; }
        public string? TaiKhoanChuyenText { get; set; }
        public Guid? NguoiDuyetId { get; set; }
        public string? NguoiDuyetText { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Diễn giải không được để trống")]
        public string? NoiDungChi { get; set; }
        public string? MoTaChiTiet { get; set; }
        public string? SoTienBangChu { get; set; }
        public bool? IsHoaDonVAT { get; set; }
        public bool IsDuyet { get; set; } = false;
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem { get; set; } = false;
        /// <summary>
        /// 1 - Chứng từ, 2 - Tạm ứng, 3 - Thanh toán tạm ứng, 4 - Đề nghị thanh toán
        /// </summary>
        public int? LoaiPhieuThuId { get; set; }

        #region MỚI - PHIẾU CHI
        /// <summary>
        /// 1 - Thực chi, 2 - Tạm ứng, 3 - Thanh toán tạm ứng
        /// </summary>
        [Required(ErrorMessage = "Loại phiếu chi không được để trống")]
        public int? LoaiPhieuChiId { get; set; } = 1;
        public string? SoHopDong { get; set; }

        [Required(ErrorMessage = "Hạng mục chi phí không được để trống")]
        public Guid? HangMucChiPhiId { get; set; }
        public string? HangMucChiPhiText { get; set; }
        /// <summary>
        /// 1: Chi phí dự án, 2: Chi phí quản lý, 3: Quỹ công ty...
        /// </summary>
        [Required(ErrorMessage = "Nguồn chi không được để trống")]
        public int? NguonChiId { get; set; }
        public string? NguonChiText { get; set; }
        public double? TongTienTruocThue { get; set; }
        public double? TienThueVAT { get; set; }
        public bool? IsDraft { get; set; } = false;

        public List<PostQuanLyChiChiTietRequest>? ListChiTiet { get; set; } = new();
        public List<PostQuanLyChiDinhKhoanRequest>? ListDinhKhoan { get; set; } = new();
        public string? JsonChiTiet { get; set; }
        public string? JsonDinhKhoan { get; set; }
        #endregion

        #region LOGIC MỚI
        public bool? IsNguoiNhan { get; set; } = false;
        public bool? DaGui { get; set; } = false;
        public bool? ThongBaoGui { get; set; }
        public bool? ChuaDuyet { get; set; } = false;
        public Guid? NguoiXacNhanId { get; set; }
        public bool? IsGui { get; set; } = false;
        public string? LyDoTraVe { get; set; } = "";
        public string? LyDoTraVeText { get; set; } = "";
        #endregion

        // Không dùng
        public decimal? ThanhToanTienMat { get; set; }
        public decimal? ThanhToanChuyenKhoan { get; set; }
        public string? LyDo { get; set; }
        public Guid? LyDoId { get; set; }
        public string? LyDo1 { get; set; }
    }
    public class PostQuanLyChiRequestValidator : AbstractValidator<PostQuanLyChiRequest>
    {
        public PostQuanLyChiRequestValidator()
        {
            RuleFor(r => r.LoaiPhieuChiId).NotEmpty().WithMessage("Loại phiếu chi không được để trống");
            RuleFor(r => r.SoPhieu).NotEmpty().WithMessage("Số phiếu chi không được để trống");
            RuleFor(r => r.NgayChungTu).NotEmpty().WithMessage("Ngày hạch toán không được để trống");
            RuleFor(r => r.NoiDungChi).NotEmpty().WithMessage("Diễn giải không được để trống");
            RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(r => r.HangMucChiPhiId).NotEmpty().WithMessage("Hạng mục chi phí không được để trống");
            RuleFor(r => r.NguonChiId).NotEmpty().WithMessage("Nguồn chi không được để trống");
        }
    }
}
