using MODELS.BASE;

namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos;

#region Loc cong viec theo du an
public sealed class GetDuAnThamGiaRequest
{
    public Guid? DuAnId { get; set; }
    public string VaiTro { get; set; } = "all";
    public string TextSearch { get; set; } = string.Empty;
    public int PageIndex { get; set; }
    public int RowPerPage { get; set; } = 20;
}

public sealed class DuAnThamGiaDto
{
    public Guid Id { get; set; }
    public string TenDuAn { get; set; } = string.Empty;
    public string ChuDauTu { get; set; } = string.Empty;
    public DateTime? DuAnTuNgay { get; set; }
    public DateTime? DuAnDenNgay { get; set; }
    public DateTime? CongViecTuNgay { get; set; }
    public DateTime? CongViecDenNgay { get; set; }
    public int TongCongViec { get; set; }
    public int CongViecHoanThanh { get; set; }
    public int CongViecTreHan { get; set; }
    public decimal TongGio { get; set; }
    public decimal GioHoanThanh { get; set; }
    public decimal TienDo { get; set; }
    public bool LaNguoiThucHien { get; set; }
    public bool LaNguoiKiemTra { get; set; }
    public bool LaAssignTo { get; set; }
    public int TongSoFile { get; set; }
}

public sealed class CongViecDuAnDto
{
    public Guid Id { get; set; }
    public string TenCongViec { get; set; } = string.Empty;
    public string NguoiThucHien { get; set; } = string.Empty;
    public string NguoiKiemTra { get; set; } = string.Empty;
    public string AssignName { get; set; } = string.Empty;
    public DateTime? DuKienTuNgay { get; set; }
    public DateTime? DuKienDenNgay { get; set; }
    public DateTime? ThucTeTuNgay { get; set; }
    public DateTime? ThucTeDenNgay { get; set; }
    public decimal GioCongDuKien { get; set; }
    public decimal SoGioThucTe { get; set; }
    public int TrangThaiId { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public decimal TienDo { get; set; }
    public bool IsTreHan { get; set; }
}

public sealed class NhanSuDuAnDto
{
    public Guid TaiKhoanId { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public int SoViecThucHien { get; set; }
    public int SoViecKiemTra { get; set; }
    public int SoViecAssignTo { get; set; }
    public int HoanThanh { get; set; }
    public int ChuaHoanThanh { get; set; }
    public int TreHan { get; set; }
    public decimal TongGio { get; set; }
}

public sealed class DuAnChiTietDashboardDto
{
    public List<CongViecDuAnDto> CongViec { get; set; } = new();
    public List<NhanSuDuAnDto> NhanSu { get; set; } = new();
}
#endregion
public class MODELQuanLyCongViec : MODELBase
{
    public Guid Id { get; set; }
    public string? TenCongViec { get; set; } = string.Empty;
    public Guid? LoaiCongViecId { get; set; } = Guid.Empty;
    public int? TongSoDongThang { get; set; } = 0;
    public Guid? DuAnId { get; set; }
    public string? DuAn { get; set; } = string.Empty;
    public Guid? GiaiDoanId { get; set; }
    public string? GiaiDoan { get; set; } = string.Empty;
    public Guid? CongViecGiaiDoanId { get; set; }
    public string? CongViecGiaiDoan { get; set; } = string.Empty;
    public Guid? CongViecLienQuanId { get; set; }
    public Guid? NguoiThucHienId { get; set; }
    public string? NguoiThucHien { get; set; } = string.Empty;
    public string? NguoiThucHienUser { get; set; } = string.Empty;
    public string? AnhDaiDienNguoiThucHien { get; set; }
    public Guid? NguoiKiemTraId { get; set; }
    public string? NguoiKiemTra { get; set; } = string.Empty;
    public int TrangThaiId { get; set; }
    public string? TrangThai { get; set; } = string.Empty;
    public DateTime? DuKienTuNgay { get; set; }
    public DateTime? DuKienDenNgay { get; set; }
    public DateTime? NgayTao { get; set; }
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
    public double TienDo { get; set; }
    public int SoLoiDaFix { get; set; }
    public double? TongSoGioTestChiTiet { get; set; }
    public int TongSoLoi { get; set; }
    public Guid? AssignTo { get; set; }
    public HashSet<string> listAssignName { get; set; }
    public string? AssignName { get; set; }
    public string? KetQuaCongViec { get; set; }
    public string? HuongDanSuDungNhanh { get; set; }
    public string? GhiChu { get; set; }
    public bool? IsThuyetTrinh { get; set; }

    public List<MODELQuanLyCongViec_PhanHoi>? DanhSachPhanHoi { get; set; }

    //TepDinhKem
    public string? FolderTemp { get; set; }
    public string? TepDinhKemIDs { get; set; }
    public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    //ChungTuId
    //them 26/5
    public List<Guid>? ListChungTuId { get; set; }
    public Guid ChungTuId { get; set; }

    public bool IsXacNhan { get; set; } = false;
    public string? HtmlFileDinhKem { get; set; }
    public string? TenDuAn { get; set; }
    public int NgayNhapViecToiDa { get; set; }
    public int? IsKeHoach { get; set; }
    public decimal? LAT { get; set; }
    public decimal? LON { get; set; }
}
public class TeamRankingRowDto : MODELBase
{
    public Guid UserId { get; set; }

    public string DisplayName { get; set; } = "";

    public decimal Score { get; set; }

    public int DoneCount { get; set; }

    public decimal DoneWeight { get; set; }
}

public class MODELQuanLyCongViecPhanViec : MODELBase
{
    public Guid Id { get; set; }
    public string? TenCongViec { get; set; } = string.Empty;
    public int? TongSoDongThang { get; set; } = 0;
    public int? STT { get; set; } = 0;
    public Guid? DuAnId { get; set; }
    public string? DuAn { get; set; } = string.Empty;
    public string? ChuDauTu { get; set; }
    public string? SChuDauTu { get; set; } = string.Empty;
    public Guid? GiaiDoanId { get; set; }
    public string? GiaiDoan { get; set; } = string.Empty;
    public Guid? CongViecGiaiDoanId { get; set; }
    public string? CongViecGiaiDoan { get; set; } = string.Empty;
    public Guid? CongViecLienQuanId { get; set; }
    public Guid? NguoiThucHienId { get; set; }
    public Guid? NguoiQuanLyId { get; set; }
    public string? NguoiThucHien { get; set; } = string.Empty;
    public string? NguoiThucHienUser { get; set; } = string.Empty;
    public string? AnhDaiDienNguoiThucHien { get; set; }
    public Guid? NguoiKiemTraId { get; set; }
    public string? NguoiKiemTra { get; set; } = string.Empty;
    public int TrangThaiId { get; set; }
    public string? TrangThai { get; set; } = string.Empty;

    public string? TinhTrangCV { get; set; } = string.Empty;
    public int? TongNSTH { get; set; } = 0;
    public int? CountViecCon { get; set; } = 0;
    public int? CountFiles { get; set; } = 0;
    public DateTime? NgayBatDau { get; set; }

    public DateTime? DuKienTuNgay { get; set; }
    public DateTime? DuKienDenNgay { get; set; }
    public DateTime? NgayTao { get; set; }
    public DateTime? NgaySua { get; set; }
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
    public double TienDo { get; set; }
    public int SoLoiDaFix { get; set; }
    public double? TongSoGioTestChiTiet { get; set; }
    public int TongSoLoi { get; set; }
    public Guid? AssignTo { get; set; }
    public HashSet<string> listAssignName { get; set; }
    public string? AssignName { get; set; }
    public string? KetQuaCongViec { get; set; }
    public string? HuongDanSuDungNhanh { get; set; }
    public string? GhiChu { get; set; }
    public bool? IsThuyetTrinh { get; set; }

    public List<MODELQuanLyCongViec_PhanHoi>? DanhSachPhanHoi { get; set; }

    //TepDinhKem
    public string? FolderTemp { get; set; }
    public string? TepDinhKemIDs { get; set; }
    public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    //ChungTuId
    //them 26/5
    public List<Guid>? ListChungTuId { get; set; }
    public Guid ChungTuId { get; set; }

    public bool IsXacNhan { get; set; } = false;
    public string? HtmlFileDinhKem { get; set; }

    public int SoCongViecCon { get; set; } = 0;
    public int ReturnCount { get; set; } = 0;
    public decimal Weight { get; set; } = 1;
    public decimal ActualHours { get; set; }
    public bool BlockedFlag { get; set; } = false;
    public int Priority { get; set; } = 1;
    // 01/12/2026: người duyệt hoàn thành (SP GetList_PhanViec_Paging; IsDuyetHTSuyRa = suy ra từ người cập nhật cuối, việc cũ chưa có nhật ký)
    public string? NguoiDuyetHT { get; set; }
    public bool IsDuyetHTSuyRa { get; set; }
    // 02/12/2026: người đăng nhập có quyền duyệt việc này (fn_QCV_CoQuyenDuyet qua sp_QCV_CoQuyenDuyet_TheoDs) — nút Duyệt ngay trên dòng
    public bool CoQuyenDuyet { get; set; }
    public bool SanSangDuyetHT { get; set; }
    public bool SanSangXacNhan { get; set; }   // 03/12/2026: xác nhận nhanh việc chờ xác nhận (SanSangXN của sp_QCV_CoQuyenDuyet_TheoDs)   // 02/12/2026: đủ điều kiện duyệt hoàn thành nhanh (nút trên cột thao tác)
    public string Status { get; set; } = string.Empty;
    public decimal? TyLe { get; set; } = 0;
    public DateTime? NgayHoanThanh { get; set; }
    public decimal? SoGioCong { get; set; }
    public string? Avatar { get; set; }
    public string? UserName { get; set; }
    public int? IsKeHoach { get; set; } = 0;
    public int? IsDuyetViec { get; set; } = 0;
    public int? IsLoi { get; set; } = 0;
    public string? KeHoach { get; set; }
    public string? BTNView { get; set; }
    public string? BTNEdit { get; set; }
    public string? BTNDelete { get; set; }
    public string? ActionHtml { get; set; }
    public string? BTNAction { get; set; }

    public bool? IsLanhDao { get; set; }

    public double? TongSoGioCong { get; set; }
    public double? SoGioCongThucHienTrongNgay { get; set; }
}


public class MODELBaoCaoDto : MODELBase
{
    public Guid Id { get; set; }
    public string? TenCongViec { get; set; } = string.Empty;
    public string? CongViecCon { get; set; } = string.Empty;
    public Guid? DuAnId { get; set; }
    public string? DuAn { get; set; } = string.Empty;
    public DateTime? DuKienTuNgay { get; set; }
    public DateTime? DuKienDenNgay { get; set; }
    public DateTime? NgayHoanThanh { get; set; }
    public Guid? GiaiDoanId { get; set; }
    public string? GiaiDoan { get; set; } = string.Empty;
    public Guid? NguoiThucHienId { get; set; }
    public string? NguoiThucHien { get; set; } = string.Empty;
    public Guid? NguoiKiemTraId { get; set; }
    public string? NguoiKiemTra { get; set; } = string.Empty;
    public int SoCongViecCon { get; set; } = 0;

    public decimal? TongThoiGianThucHien { get; set; }


    public int? CountViecCon { get; set; } = 0;



    public int? TongSoDongThang { get; set; } = 0;
    public int? STT { get; set; } = 0;

    public string? ChuDauTu { get; set; }
    public string? SChuDauTu { get; set; } = string.Empty;

    public Guid? CongViecGiaiDoanId { get; set; }
    public string? CongViecGiaiDoan { get; set; } = string.Empty;
    public Guid? CongViecLienQuanId { get; set; }
    public string? BtnEdit { get; set; }
    public string? BtnDelete { get; set; }
    public string? BtnAdd { get; set; }
    public decimal? TyLe { get; set; } = 0;


    public double? GioCongDuKien { get; set; }


    public string? NguoiThucHienUser { get; set; } = string.Empty;
    public string? AnhDaiDienNguoiThucHien { get; set; }

    public int TrangThaiId { get; set; }
    public string? TrangThai { get; set; } = string.Empty;

    public string? TinhTrangCV { get; set; } = string.Empty;
    public int? TongNSTH { get; set; } = 0;

    public int? CountFiles { get; set; } = 0;
    public DateTime? NgayBatDau { get; set; }


    public DateTime? NgayTao { get; set; }
    /// <summary>
    /// Tính theo giờ
    /// </summary>

    public DateTime? ThucTeTuNgay { get; set; }
    public DateTime? ThucTeDenNgay { get; set; }
    public double? SoGioThucTe { get; set; }
    /// <summary>
    /// Tính theo giờ
    /// </summary>
    public double? ThoiGianTest { get; set; }

    public double TienDo { get; set; }
    public int SoLoiDaFix { get; set; }
    public double? TongSoGioTestChiTiet { get; set; }
    public int TongSoLoi { get; set; }
    public Guid? AssignTo { get; set; }
    public HashSet<string> listAssignName { get; set; }
    public string? AssignName { get; set; }
    public string? KetQuaCongViec { get; set; }
    public string? HuongDanSuDungNhanh { get; set; }
    public string? GhiChu { get; set; }
    public bool? IsThuyetTrinh { get; set; }

    public List<MODELQuanLyCongViec_PhanHoi>? DanhSachPhanHoi { get; set; }

    //TepDinhKem
    public string? FolderTemp { get; set; }
    public string? TepDinhKemIDs { get; set; }
    public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    //ChungTuId
    //them 26/5
    public List<Guid>? ListChungTuId { get; set; }
    public Guid ChungTuId { get; set; }

    public bool IsXacNhan { get; set; } = false;
    public string? HtmlFileDinhKem { get; set; }


    public int ReturnCount { get; set; } = 0;
    public decimal Weight { get; set; } = 1;
    public decimal ActualHours { get; set; }
    public bool BlockedFlag { get; set; } = false;
    public int Priority { get; set; } = 1;
    public string Status { get; set; } = string.Empty;
    public decimal? SoGioCong { get; set; }

}

public class MODELCongViecFromDuAn : MODELBase
{
    public Guid Id { get; set; }
    public int? STT { get; set; } = 0;
    public string? TenCongViec { get; set; } = string.Empty;
    public DateTime? NgayBatDau { get; set; }
    public string? TinhTrangCV { get; set; } = string.Empty;

    public double? TongThoiGianThucHien { get; set; } = 0;

    public string? NguoiThucHien { get; set; } = string.Empty;
    public int SoCongViecCon { get; set; } = 0;

    public string? UserName { get; set; }
    public string? Avatar { get; set; }
}
public class MODELPhanViecCon
{
    public Guid Id { get; set; }
    public string TenCongViecCon { get; set; }
    public DateTime? NgayTao { get; set; }
    public DateTime? NgayBatDau { get; set; }
    public DateTime? NgayHoanThanh { get; set; }
    public string TinhTrang { get; set; }
    public string TrangThai { get; set; }
    public double? SoGioCong { get; set; }
}
public class MODELPhanViecChuDauTu
{
    public Guid Id { get; set; }
    public string ChuDauTu { get; set; }
    public int? Tong { get; set; } = 0;
    public double? SoGioCong { get; set; }
}
public class MODELQuanLyCongViecTK : MODELBase
{
    public int? Tong { get; set; } = 0;
    public int? TongSoDongThang { get; set; } = 0;

}


#region dashboard cv
public sealed class GetPhanViecDashboardRequest
{
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
}

public sealed class PhanViecDashboardRawDto
{
    public string SummaryJson { get; set; } = "{}";
    public string AllPeopleJson { get; set; } = "[]";
    public string MyDepartmentPeopleJson { get; set; } = "[]";
    public string DepartmentsJson { get; set; } = "[]";
    public string ProjectsJson { get; set; } = "[]";
    public string AllTimelineJson { get; set; } = "[]";
    public string MyTimelineJson { get; set; } = "[]";
}

public sealed class PhanViecDashboardDto
{
    public PhanViecDashboardSummaryDto Summary { get; set; } = new();
    public List<PhanViecPersonChartDto> AllPeople { get; set; } = new();
    public List<PhanViecPersonChartDto> MyDepartmentPeople { get; set; } = new();
    public List<PhanViecDepartmentChartDto> Departments { get; set; } = new();
    public List<PhanViecProjectChartDto> Projects { get; set; } = new();
    public List<PhanViecTimelineChartDto> AllTimeline { get; set; } = new();
    public List<PhanViecTimelineChartDto> MyTimeline { get; set; } = new();
}

public sealed class PhanViecDashboardSummaryDto
{
    public int TotalWorks { get; set; }
    public int TotalPeople { get; set; }
    public int TotalDepartments { get; set; }
    public int TotalProjects { get; set; }
    public decimal TotalHours { get; set; }
    public int CompletedWorks { get; set; }
    public int IncompleteWorks { get; set; }
    public Guid? MyDepartmentId { get; set; }
    public string MyDepartmentName { get; set; } = string.Empty;
}

public class PhanViecPersonChartDto
{
    public Guid? Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public int WorkCount { get; set; }
    public decimal TotalHours { get; set; }
    public decimal CompletedHours { get; set; }
    public decimal IncompleteHours { get; set; }
    public bool IsMine { get; set; }
}

public sealed class PhanViecDepartmentChartDto : PhanViecPersonChartDto
{
    public int PeopleCount { get; set; }
}

public sealed class PhanViecProjectChartDto
{
    public Guid? Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public int WorkCount { get; set; }
    public int PeopleCount { get; set; }
    public decimal TotalHours { get; set; }
}

public sealed class PhanViecTimelineChartDto
{
    public DateTime Date { get; set; }
    public int WorkCount { get; set; }
    public decimal TotalHours { get; set; }
}
public sealed class GetProjectHoverPreviewRequest
{
    public Guid DuAnId { get; set; }
}

public sealed class MODELProjectHoverPreview
{
    public Guid Id { get; set; }
    public string MaDuAn { get; set; } = string.Empty;
    public string TenDuAn { get; set; } = string.Empty;
    public string? ChuDauTu { get; set; }
    public string? GiaiDoan { get; set; }
    public DateTime? ThoiGianBatDau { get; set; }
    public DateTime? ThoiGianKetThuc { get; set; }
    public decimal TongGioCong { get; set; }
    public long TongCongViec { get; set; }
    public int SoCongViecHoanThanh { get; set; }
    public decimal TyLeHoanThanh { get; set; }
    public int SoNguoiThamGia { get; set; }
    public string? TenCongViecMoiNhat { get; set; }
    public string? NguoiThucHienMoiNhat { get; set; }
    public string? AvatarNguoiThucHienMoiNhat { get; set; }
    public string? TrangThaiCongViecMoiNhat { get; set; }
    public DateTime? NgayCapNhatCongViecMoiNhat { get; set; }
}
public class MODELQuanLyCongViecTimeline
{
    public string EventId { get; set; }

    public Guid CongViecId { get; set; }

    public Guid DoiTuongId { get; set; }

    public string LoaiDoiTuong { get; set; }

    public string LoaiSuKien { get; set; }

    public string TieuDe { get; set; }

    public string NoiDung { get; set; }

    public string TenNguoiThucHien { get; set; }

    public DateTime CreatedDate { get; set; }
}
public class GetLichSuTongHopRequest
{
    public Guid CongViecId { get; set; }
}
#endregion

#region Nhac viec
// BACKEND: đặt các đoạn sau vào đúng Model, Service và QuanLyCongViecController đang có.
// Dùng cùng _unitOfWork, _contextAccessor, BaseResponse và TAIKHOAN của GetListPhanViec.
// using Microsoft.Data.SqlClient; using System.Data;

public class GetNhacViecDuKienRequest
{
    public int? Nam { get; set; }
    public int? Thang { get; set; }
}
public class MODELNhacViecDuKien
{
    public Guid Id { get; set; }
    public string TenCongViec { get; set; } = string.Empty;
    public string? DuAn { get; set; }
    public DateTime DuKienDenNgay { get; set; }
    public int TrangThaiId { get; set; }
    public double TienDo { get; set; }
    public int Priority { get; set; }
    public bool BlockedFlag { get; set; }
    public bool DaXem { get; set; }
}
public class MODELNhacViecDaXemResult
{
    public bool Success { get; set; }
}
public class DanhDauNhacViecDaXemRequest
{
    public Guid CongViecId { get; set; }
}
#endregion

#region quản lý file cho du an

public class GetTepCongViecDuAnRequest
{
    public Guid DuAnId { get; set; }

    public int PageIndex { get; set; }

    public int RowPerPage { get; set; } = 100;
}

public class MODELTepCongViecDuAn
{
    public Guid Id { get; set; }

    public Guid CongViecId { get; set; }

    public string TenCongViec { get; set; } = "";

    public string TenFile { get; set; } = "";

    public string TenMoRong { get; set; } = "";

    public double DoLon { get; set; }

    public string Url { get; set; } = "";

    public string TenTapTinFull => TenFile + TenMoRong;

    public DateTime? NgayCapNhatMoiNhat { get; set; }
}

public class TepDuAnTreeNode
{
    public string Key { get; set; } = "";

    public string ParentKey { get; set; } = "root";

    public string Text { get; set; } = "";
}

public class TepDuAnTreeResponse
{
    public List<MODELTepCongViecDuAn> Files { get; set; } = new();

    public List<TepDuAnTreeNode> TreeNodes { get; set; } = new();
}

public class TepCongViecDuAnVm
{
    public Guid DuAnId { get; set; }

    public List<MODELTepCongViecDuAn> Files { get; set; } = new();

    public List<TepDuAnTreeNode> TreeNodes { get; set; } = new();

    public int PageIndex { get; set; }

    public int PageSize { get; set; }

    public long TotalRow { get; set; }
}



#endregion
#region Request
public sealed class PersonalDashboardRequest
{
    public Guid TaiKhoanId { get; set; }
    public DateTime TuNgay { get; set; }
    public DateTime DenNgay { get; set; }
    public int Nam { get; set; }
    // all: theo kỳ; today: hôm nay; week: tuần này; priority: quan trọng/khẩn cấp.
    public string QuickFilter { get; set; } = "all";
}
#endregion

#region Nhân sự và model của view
public sealed class PersonalAccount
{
    public Guid Id { get; set; }
    public string HoTen { get; set; } = string.Empty;
}

public sealed class CongViecCaNhanViewModel
{
    public Guid TaiKhoanId { get; set; }
    public List<PersonalAccount> NhanSu { get; set; } = new List<PersonalAccount>();
}
#endregion

#region Công việc chính và công việc chi tiết
// Không sealed vì PersonalTaskRow kế thừa để nhận kết quả SQL.
public class PersonalTask
{
    public Guid Id { get; set; }
    // null: công việc chính; có giá trị: ID công việc chính chứa chi tiết này.
    public Guid? ParentId { get; set; }
    public Guid DuAnId { get; set; }
    public string TenCongViec { get; set; } = string.Empty;
    public string TenDuAn { get; set; } = string.Empty;

    public Guid? NguoiThucHienId { get; set; }
    public Guid? NguoiKiemTraId { get; set; }
    public List<Guid> AssignToIds { get; set; } = new List<Guid>();

    public int TrangThaiId { get; set; }
    // Tên trạng thái dạng text, không trả HTML.
    public string TrangThai { get; set; } = string.Empty;
    public bool IsXacNhan { get; set; }
    public bool IsMoiDangKy { get; set; }
    public bool IsChoDuyetMoi { get; set; }
    public bool IsChoDuyetHoanThanh { get; set; }

    public bool IsImportant { get; set; }
    public bool IsUrgent { get; set; }
    public DateTime? NgayTao { get; set; }
    public DateTime? DuKienTuNgay { get; set; }
    public DateTime? DuKienDenNgay { get; set; }
    public DateTime? ThucTeDenNgay { get; set; }
    public decimal SoGioCong { get; set; }

    // Các trường sau được service tính theo nhân sự đang chọn.
    public bool IsRelated { get; set; }
    public bool IsLate { get; set; }
    // execute / review / assign.
    public List<string> Roles { get; set; } = new List<string>();
    // done / completion / approval / new / open.
    public string StatusKey { get; set; } = "open";
    // todo / doing / approval / done.
    public string KanbanKey { get; set; } = "todo";
}

// DTO nhận kết quả stored procedure; service chuyển JSON thành AssignToIds.
public sealed class PersonalTaskRow : PersonalTask
{
    // Ví dụ: ["12345678-1234-1234-1234-123456789012"]
    public string AssignToIdsJson { get; set; } = "[]";
}
#endregion

#region Dự án tham gia
public sealed class PersonalProject
{
    public Guid Id { get; set; }
    public string TenDuAn { get; set; } = string.Empty;
    public List<string> Roles { get; set; } = new List<string>();
}

// DTO nhận kết quả SQL trước khi service tạo PersonalProject.
public sealed class PersonalProjectRow
{
    public Guid Id { get; set; }
    public string TenDuAn { get; set; } = string.Empty;
    public bool LaNguoiThucHien { get; set; }
    public bool LaNguoiKiemTra { get; set; }
    public bool LaAssignTo { get; set; }
}
#endregion

#region Thống kê công việc
public sealed class PersonalSummary
{
    public int MainTasks { get; set; }
    public int ExecutedMainTasks { get; set; }
    public int DetailTasks { get; set; }
    public int ExecutedDetailTasks { get; set; }
    public int Projects { get; set; }

    public int DoneOnTime { get; set; }
    public int DoneLate { get; set; }
    public int OpenOnTime { get; set; }
    public int OpenLate { get; set; }

    public int NewTasks { get; set; }
    public int PendingNew { get; set; }
    public int PendingCompletion { get; set; }
}
#endregion

#region Giờ công và xếp hạng
public sealed class PersonalMonthlyHours
{
    public int Thang { get; set; }
    public decimal SoGioCong { get; set; }
    public decimal SoGioOT { get; set; }
    public decimal SoGioCongOTWeekend { get; set; }
}

public sealed class PersonalRanking
{
    public Guid TaiKhoanId { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public int CompletedMainTasks { get; set; }
    public decimal TotalHours { get; set; }
}
#endregion

#region Dữ liệu dashboard trả về FE
public sealed class PersonalDashboardData
{
    public Guid TaiKhoanId { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public int AnnualYear { get; set; }
    public string ComparisonScope { get; set; } = string.Empty;

    public PersonalSummary Summary { get; set; } = new PersonalSummary();
    public List<PersonalTask> Tasks { get; set; } = new List<PersonalTask>();
    public List<PersonalProject> Projects { get; set; } = new List<PersonalProject>();
    public List<PersonalMonthlyHours> AnnualHours { get; set; } = new List<PersonalMonthlyHours>();
    public List<PersonalRanking> Rankings { get; set; } = new List<PersonalRanking>();
}
#endregion

// Số công việc của 6 tab trạng thái màn Phân việc — một lượt quét (sp_DUAN_QUANLYCONGVIEC_PhanViec_DemTab, 30/11/2026)
public class MODELDemTabPhanViec
{
    public int TatCa { get; set; }
    public int ChoDuyet { get; set; }
    public int HoanThanh { get; set; }
    public int CaNhan { get; set; }
    public int TheoDoi { get; set; }
    public int ViecDen { get; set; }
    public int ChuaXacDinh { get; set; }   // 01/12/2026: việc chưa có người thực hiện
}
