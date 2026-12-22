using FluentValidation;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Requests;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests
{
    public class PostQuanLyDeNghiThanhToanRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public string? LyDo { get; set; }
        public Double? SoTienThanhToan { get; set; }
        public string? SoTienThanhToan_Chu { get; set; }
        public bool IsDuyet { get; set; } = false;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Ghi chú bắt buộc nhập")]
        public string? GhiChu { get; set; }
        public Guid? TongGiamDocId { get; set; }
        public Guid? TruongPhongId { get; set; }
        public Guid? NguoiDuyetId { get; set; }
        public string? BoPhan { get; set; }
        public int? ChucVuNguoiDuyet { get; set; }
        public bool? checkTongGiamDocDuyet { get; set; }
        public bool? checkTruongPhongDuyet { get; set; }
        public bool? checkKeToanDuyet { get; set; }
        public string? NguoiDeNghi { get; set; }
        public bool IsTaiKhoanKeToan { get; set; } = false;
        public Guid? KeToanId { get; set; }
        public bool? XacNhanNguoiTao { get; set; } = false;
        public List<PostDeNghiThanhToanChiTietRequest>? listchitiet { get; set; }
        public bool? DaDuyet { get; set; } = false;
        public int? TrangThaiChiId { get; set; } = 0;
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem { get; set; } = false;
        public string? PhongBan { get; set; }
        public bool? IsTrangThai { get; set; } = false;
        public Guid? NguoiXacNhanId { get; set; }
        #region LOGIC MỚI
        public bool? IsNguoiNhan { get; set; } = false;
        public bool? DaGui { get; set; } = false;
        public string? NguoiXacNhan { get; set; }
        public bool? ThongBaoGui { get; set; }
        public bool? ChuaDuyet { get; set; } = false;
        public bool? IsGui { get; set; } = false;
        public string? LyDoTraVe { get; set; } = "";
        public string? LyDoTraVeText { get; set; } = "";
        #endregion
        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        // Trưởng phòng, Kế toán và CEO
        public bool IsNguoiDuyet { get; set; } = false;
        public bool IsTraVe { get; set; } = false;
        public bool IsView { get; set; } = false;
        public Guid? NguoiYeuCauId { get; set; }
        public int Level { get; set; }
        public bool IsQuyTrinhTuDong { get; set; } = false;

        public bool? IsTruongPhongDuyet { get; set; } = false;

        public bool? IsCEODuyet { get; set; } = false;

        public bool? IsKeToanDuyet { get; set; } = false;
    }
    public class PostQuanLyDeNghiThanhToanRequestValidator : AbstractValidator<PostQuanLyDeNghiThanhToanRequest>
    {
        public PostQuanLyDeNghiThanhToanRequestValidator()
        {

            RuleFor(r => r.LyDo).NotEmpty().WithMessage("Vui lòng nhập lý do");

            //RuleFor(r => r.NguoiDuyetId).NotEmpty().WithMessage("Vui lòng chọn người duyệt");
            //RuleFor(r => r.ThanhPhanDiCongTacIds).NotEmpty().WithMessage("Vui lòng chọn thành phần đi công tác");
            RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
