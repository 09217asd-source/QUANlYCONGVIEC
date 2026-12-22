using FluentValidation;
using MODELS.BASE;

namespace MODELS.TAICHINH.QUANLYTHU.Requests;

public class PostQuanLyThuRequest : BaseRequest
{
    public Guid Id { get; set; }
    public Guid? DuAnId { get; set; }
    public int? PhuongThucThanhToan { get; set; }
    public string? PhuongThucThanhToanText { get; set; }
    public string? SoPhieu { get; set; }
    public Guid? NguoiNopTienId { get; set; }
    public string? NguoiNopTienText { get; set; }
    public Guid? ChungTuId { get; set; }
    public string? ChungTuText { get; set; }
    public DateTime? NgayChungTu { get; set; }
    public decimal? TongThu { get; set; } = 0;
    public Guid? PhanLoaiThuChiId { get; set; }
    public string? PhanLoaiThuChiText { get; set; }
    public Guid? TaiKhoanChuyenId { get; set; }
    public string? TaiKhoanChuyenText { get; set; }
    public Guid? NguoiDuyetId { get; set; }
    public string? NguoiDuyetText { get; set; }
    public string? NoiDungThu { get; set; }
    public string? MoTaChiTiet { get; set; }
    public string? SoTienBangChu { get; set; }
    public bool? IsHoaDonVAT { get; set; }
    public bool IsDuyet { get; set; } = false;
    public string? FolderTemp { get; set; }
    public string? TepDinhKemIDs { get; set; }
    public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    public bool IsTepDinhKem { get; set; } = false;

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

    public string? NguoiNopTien { get; set; }
    public int? ChungTuGoc { get; set; }
    public bool? IsTienMat { get; set; }
    public bool? IsChuyenKhoan { get; set; }
    public double? SoTienMat { get; set; }
    public double? SoTienChuyenKhoan { get; set; }

    public Guid? LoaiHopDongId { get; set; }
    public string? SoHopDong { get; set; }
    public DateTime? NgayKy { get; set; }

    public double? GiaTriHopDong { get; set; } = 0;
    public double? DaThuLuyKe { get; set; } = 0;

    // Giao dịch chuyển khoản, ghi trên các dòng định khoản của phiếu
    public Guid? NganHangId { get; set; }
    public string? TaiKhoanNganHang { get; set; }
    public string? SoGiaoDich { get; set; }
    public DateTime? NgayGiaoDich { get; set; }

    // Hóa đơn xuất cho khách, ghi cùng chỗ với giao dịch chuyển khoản
    public string? HoaDonKyHieu { get; set; }
    public string? HoaDonSo { get; set; }
    public DateTime? HoaDonNgay { get; set; }

    /// <summary>true: lưu rồi gửi duyệt; false: lưu nháp</summary>
    public bool GuiDuyet { get; set; }
    /// <summary>NHAP, CHO, DUYET</summary>
    public string TrangThai { get; set; } = "NHAP";

    public string? JsonDinhKhoan { get; set; }
    public List<PostQuanLyThuChiTietRequest>? ChiTiets { get; set; } = new List<PostQuanLyThuChiTietRequest>();
}

public class PostQuanLyThuRequestValidator : AbstractValidator<PostQuanLyThuRequest>
{
    public PostQuanLyThuRequestValidator()
    {
        RuleFor(r => r.SoPhieu).NotEmpty().WithMessage("Số phiếu không được để trống");
        RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        RuleFor(r => r.NgayChungTu).NotEmpty().WithMessage("Ngày thu không được để trống");
        RuleFor(r => r.SoHopDong).NotEmpty().WithMessage("Số hợp đồng không được để trống");
        RuleFor(r => r.LoaiHopDongId).NotEmpty().WithMessage("Loại hợp đồng không được để trống");

        RuleFor(r => r.NguoiNopTien).NotEmpty().WithMessage("Người nộp tiền không được để trống");
        RuleFor(r => r.LyDo).NotEmpty().WithMessage("Lý do nộp không được để trống");


    }
}
