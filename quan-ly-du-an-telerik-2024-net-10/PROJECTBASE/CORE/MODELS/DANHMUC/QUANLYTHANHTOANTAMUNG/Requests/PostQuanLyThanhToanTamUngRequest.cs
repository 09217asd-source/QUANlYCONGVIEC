using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests
{
    public class PostQuanLyThanhToanTamUngRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public string? LyDo { get; set; }
        public Double? SoTienTamUng { get; set; }
        public string? SoTienTamUng_Chu { get; set; }
        public List<Guid>? ThanhPhanDiCongTacIds { get; set; }
        //public List<PostThanhToanTamUngChiTietRequest>? listTamUngChiTiet { get; set; }
        //them IsDuyet
        public bool IsDuyet { get; set; } = false;
        public string? SoTamUng { get; set; } = DateTime.Now.ToString("HHmmddMMyyyy");
        public DateTime? NgayTamUng { get; set; }
        public string? GhiChu { get; set; }
        public Guid? TongGiamDocId { get; set; }
        public Guid? TruongPhongId { get; set; }
        public Guid? NguoiDuyetId { get; set; }
        public string? BoPhan { get; set; }
        public string? NguoiYeuCau { get; set; }
        public int? ChucVuNguoiDuyet { get; set; }
        public bool DaDuyet { get; set; } = false;

        public double? SoTienThanhToanTamUng { get; set; }

        public double? SoTienThanhToanTamUngDaTamUngKyTruoc { get; set; }

        public double? SoTienThanhToanTamUngDeNghi { get; set; }

        public double? SoTienThanhToanTamUngThua { get; set; }

        public double? SoTienThanhToanTamUngBoXung { get; set; }

        public string? SoTienThanhToanTamUng_Chu { get; set; }

        public string? NguoiDeNghi { get; set; }

        public string? NoiDung { get; set; }

        public string? SoThanhToanTamUng { get; set; }
        public string? ChungTu { get; set; }

        public DateTime? NgayThanhToanTamUng { get; set; }
        //TepDinhKem
        public string FolderUploadTTTU { get; set; } = Guid.NewGuid().ToString();
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem { get; set; } = false;
        public double? SoTienTamUngKyTruoc { get; set; }
        public string? ThanhPhanDiCongTac { get; set; }
        public bool IsTaiKhoanKeToan { get; set; } = false;
        public Guid? KeToanId { get; set; }
        public int? TrangThaiThuHoiId { get; set; }
        public bool? checkTongGiamDocDuyet { get; set; }
        public bool? checkTruongPhongDuyet { get; set; }
        public bool? checkKeToanDuyet { get; set; }
        public bool XacNhanNguoiTao { get; set; } = false;
        public string? PhongBan { get; set; }
        public bool? ChuaDuyet { get; set; } = false;
        public string? LyDoTraVeText { get; set; } = "";
        public string? LyDoTraVe { get; set; } = "";
        #region LOGIC MỚI
        public bool? IsNguoiNhan { get; set; } = false;
        public bool? IsTrangThai { get; set; } = false;
        public bool? DaGui { get; set; } = false;
        public string? NguoiXacNhan { get; set; }
        public Guid? NguoiXacNhanId { get; set; }
        public bool? ThongBaoGui { get; set; }
        public bool? IsGui { get; set; } = false;
        public string? NgayTaoTest { get; set; }

        #endregion

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }
        public Guid? NguoiDeNghiId { get; set; }
        public bool IsView { get; set; } = false;
        /// <summary>
        /// Trưởng phòng, Kế toán và CEO gửi đơn về cho 1 người đã có trong lịch sử thì được xem là trả về
        /// </summary>
        public bool IsTraVe { get; set; } = false;
        // Trưởng phòng, Kế toán và CEO
        public bool IsNguoiDuyet { get; set; } = false;
        public Guid? TamUngId { get; set; }
        public int Level { get; set; }
        public bool IsQuyTrinhTuDong { get; set; } = false;

        public bool? IsTruongPhongDuyet { get; set; } = false;

        public bool? IsCEODuyet { get; set; } = false;

        public bool? IsKeToanDuyet { get; set; } = false;
    }
    public class PostQuanLyThanhToanTamUngRequestValidator : AbstractValidator<PostQuanLyThanhToanTamUngRequest>
    {
        public PostQuanLyThanhToanTamUngRequestValidator()
        {

            RuleFor(r => r.ChungTu).NotEmpty().WithMessage("Vui lòng nhập phiếu tạm ứng kỳ trước");
            RuleFor(r => r.TamUngId).NotEmpty().WithMessage("Vui lòng chọn phiếu tạm ứng kỳ trước");
            RuleFor(r => r.ThanhPhanDiCongTacIds).NotEmpty().WithMessage("Vui lòng chọn thành phần đi công tác");
            RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
