using FluentValidation;
using MODELS.BASE;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYCONGVIEC.Requests;
public class BatDauCongViecRequest
{
    [Required]
    public Guid? CongViecId { get; set; }

    public DateTime? ThucTeTuNgay { get; set; } = DateTime.Now;

    public string? GhiChu { get; set; }
}
public class GiaoViecRequest
{
    [Required]
    public Guid? CongViecId { get; set; }
    public Guid? DuAnId { get; set; }

    [Required(ErrorMessage = "Người thực hiện bắt buộc chọn")]
    public Guid? NguoiThucHienId { get; set; }

    public Guid? NguoiKiemTraId { get; set; }

    public Guid? AssignTo { get; set; }

    public DateTime? DuKienTuNgay { get; set; }
    public DateTime? DuKienDenNgay { get; set; }

    public decimal? GioCongDuKien { get; set; }

    public string? GhiChu { get; set; }

    public string? TenCongViec { get; set; }
    public string? TenDuAn { get; set; }
}

public class PostCongViecLapKeHoachVm
{
    public Guid? Id { get; set; }                     // create có thể null/empty
    public string? TenCongViec { get; set; }

    public Guid? NguoiThucHienId { get; set; }
    public string? NguoiThucHien { get; set; }

    public Guid? CongViecGiaiDoanId { get; set; }
    public string? CongViecGiaiDoan { get; set; }

    public DateTime? DuKienTuNgay { get; set; }
    public DateTime? DuKienDenNgay { get; set; }

    public int? TrangThaiId { get; set; }
    public int? IsKeHoach { get; set; }
    public string? KeHoach { get; set; }

    public Guid? DuAnId { get; set; }
    public Guid? GiaiDoanId { get; set; }

    // filter params gửi kèm
    public Guid? CongViecGiaiDoanId_Filter { get; set; }
    public string? TextSearch { get; set; }
}
public class MODELKiemTraLanhDaoNhieuCap
{
    public bool IsLanhDaoNhieuCap { get; set; }
}
public class PostQuanLyCongViecRequest : BaseRequest
{
    public Guid Id { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Tên công việc bắt buộc nhập")]
    public string? TenCongViec { get; set; }
    [Required(ErrorMessage = "Dự án bắt buộc chọn")]
    public Guid? DuAnId { get; set; }
    public Guid? LoaiCongViecId { get; set; } = Guid.Empty;
    public Guid? GiaiDoanId { get; set; }
    public Guid? CongViecGiaiDoanId { get; set; }
    public Guid? CongViecLienQuanId { get; set; }
    //[Required(ErrorMessage = "Người thực hiện bắt buộc chọn")]
    public Guid? NguoiThucHienId { get; set; }
    //[Required(ErrorMessage = "Người kiểm tra bắt buộc chọn")]
    public Guid? NguoiKiemTraId { get; set; }
    public Guid? CurrentId { get; set; }
    public Guid? NguoiQuanLyId { get; set; }
    public Guid? CEOId { get; set; }
    public Guid? PhuTrachId { get; set; }
    public int TrangThaiId { get; set; } = 1;
    public string? TrangThai { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Dự kiến từ ngày không được để trống")]
    public DateTime? DuKienTuNgay { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Dự kiến đến ngày không được để trống")]
    public DateTime? DuKienDenNgay { get; set; }
    public DateTime? NgayHoanThanh { get; set; }
    /// <summary>
    /// Tính theo giờ
    /// </summary>
    public double? GioCongDuKien { get; set; }
    public DateTime? ThucTeTuNgay { get; set; }
    public DateTime? ThucTeDenNgay { get; set; }
    public double? SoGioThucTe { get; set; }
    /// <summary>
    /// Tính theo giờ
    /// </summary>
    public double? ThoiGianTest { get; set; }
    public double? TongThoiGianThucHien { get; set; }
    public double? TienDo { get; set; }
    public Guid? AssignTo { get; set; }
    public string? AssignName { get; set; }
    public string? KetQuaCongViec { get; set; }
    public string? HuongDanSuDungNhanh { get; set; }
    public string? idPopup { get; set; }
    public string? GhiChu { get; set; }

    //TepDinhKem
    public string? FolderTemp { get; set; }
    public string? TepDinhKemIDs { get; set; }
    public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    public bool IsTepDinhKem { get; set; } = false;

    public List<PostQuanLyChiTietCongViecLoiRequest> listCongViecLoi { get; set; } = new List<PostQuanLyChiTietCongViecLoiRequest>();
    public List<PostQuanLiCongViec_ChiTietRequest>? listCongViecChiTiet { get; set; } = new List<PostQuanLiCongViec_ChiTietRequest>();
    public List<PostChiTietCongViecRequest>? listChiTiet { get; set; } = new List<PostChiTietCongViecRequest>();


    //public List<PostSubTaskRequests>? ListSubTask { get; set; } = new List<PostSubTaskRequests>();

    public bool? IsThuyetTrinh { get; set; } = true;
    //them 26/5
    public List<Guid>? ListChungTuId { get; set; }
    public Guid ChungTuId { get; set; }
    public bool IsXacNhan { get; set; } = false;


    /// <summary>
    /// Khi công việc đã hoàn thành thì chỉ có Trưởng phòng và CEO mới có quyền cập nhật dữ liệu
    /// </summary>

    public bool IsAllowedToUpdate { get; set; } = true;

    /// <summary>
    /// Nếu trưởng phòng xem công việc thì sẽ hiển thị nút lưu là duyệt
    /// </summary>

    public bool IsTruongPhong { get; set; } = false;
    public bool IsCEO { get; set; } = false;
    public bool IsRefresh { get; set; } = true;
    public bool IsDashBoard { get; set; } = false;
    public string? TenDuAn { get; set; }
    public string? NguoiThucHien { get; set; }
    public string? CongViecGiaiDoan { get; set; }
    public string? KeHoach { get; set; }
    public string? TenCongViecCon { get; set; }
    public string? NhomCongViec { get; set; }
    public int NgayNhapViecToiDa { get; set; }
    public int? IsKeHoach { get; set; }

    public bool? IsDuyet { get; set; } = false;

    // 15/12/2026 P0 an toàn khi lưu popup công việc
    /// <summary>Giá trị các ô chính lúc mở popup (JSON, máy chủ phát) — gửi lại để phát hiện người khác vừa sửa.</summary>
    public string? BanGoc { get; set; }
    /// <summary>Người dùng đã chọn «Lưu đè» sau khi được báo có người vừa sửa.</summary>
    public bool GhiDe { get; set; } = false;
    /// <summary>Id các dòng việc con người dùng ĐÃ BẤM XOÁ trong popup (phẩy ngăn). Dòng vắng mặt khác được giữ.</summary>
    public string? XoaViecConIds { get; set; }

    public string? Sender { get; set; }

    public Guid? YeuCauId { get; set; }

    public decimal? LAT { get; set; }
    public decimal? LON { get; set; }
}

public class PostQuanLyCongViecRequestValidator : AbstractValidator<PostQuanLyCongViecRequest>
{
    public PostQuanLyCongViecRequestValidator()
    {
        RuleFor(x => x.DuKienDenNgay)
            .GreaterThanOrEqualTo(x => x.DuKienTuNgay)
            .WithMessage("Ngày dự kiến kết thúc phải lớn hơn hoặc bằng ngày dự kiến bắt đầu");
        RuleFor(x => x.ThucTeDenNgay)
            .GreaterThanOrEqualTo(x => x.ThucTeTuNgay)
            .WithMessage("Ngày thực tế kết thúc phải lớn hơn hoặc bằng ngày thực tế bắt đầu");

        RuleFor(x => x.DuKienTuNgay).NotEmpty().WithMessage("Dự kiến từ ngày không được để trống");
        RuleFor(x => x.DuKienDenNgay).NotEmpty().WithMessage("Dự kiến đến ngày không được để trống");

        // Nếu trạng thái công việc = 4 (Đang chờ test) thì cần nhập Kết quả công việc
        When(x => x.TrangThaiId == 4 && x.AssignTo != x.NguoiThucHienId, () =>
        {
            RuleFor(x => x.KetQuaCongViec).NotEmpty().WithMessage("Kết quả công việc không được để trống");
        });
    }
}

public class GetListNhanSuChamCongRequest
{
    public DateTime? TuNgay { get; set; }

    public DateTime? DenNgay { get; set; }

    public Guid? DonViId { get; set; }

    public Guid? PhongBanId { get; set; }

    [StringLength(4000, ErrorMessage = "Từ khóa tối đa 4.000 ký tự.")]
    public string? TextSearch { get; set; }

    // Kendo gửi trang bắt đầu từ 1.
    [Range(1, int.MaxValue, ErrorMessage = "Trang không hợp lệ.")]
    public int Page { get; set; } = 1;

    [Range(1, 100, ErrorMessage = "Số dòng mỗi trang từ 1 đến 100.")]
    public int PageSize { get; set; } = 20;
}


public class MODELChamCongNhanSu
{
    public Guid Id { get; set; }

    public string? MaNV { get; set; }
    public string? UserName { get; set; }

    public string? HoLot { get; set; }
    public string? Ten { get; set; }
    public string? HoTen { get; set; }

    public Guid? DonViId { get; set; }
    public string? TenDonVi { get; set; }

    public Guid? PhongBanId { get; set; }
    public string? TenPhongBan { get; set; }

    public Guid? ChucVuId { get; set; }
    public string? TenChucVu { get; set; }

    public int SoNgayChamCongTaiMay { get; set; }

    public int SoNgayChamCongTaiHienTruong { get; set; }

    public int TongSoNgayChamCong { get; set; }
}