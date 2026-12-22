namespace MODELS.DUAN.QUANLYDUAN.Requests;

public class GetListQuanLyDuAnRequest : GetListPagingRequest
{
    public Guid? KeHoachMauId { get; set; }
    public Guid? GiaiDoanId { get; set; }
    public Guid? CongViecId { get; set; }
    public Guid? DuAnId { get; set; }
    public Guid? CongViecTrongGiaiDoanId { get; set; }
    public int LoaiDuAnId { get; set; }
    public int? TrangThaiId { get; set; }
    public string? TrangThai { get; set; }
    public Guid? NguoiChuTriId { get; set; }
    public Guid? NguoiThucHienId { get; set; }
    public string? ChuDauTu { get; set; }
    public Guid? ChuDauTuId { get; set; }
    public Guid? TinhThanhId { get; set; }
    public int? Nam { get; set; }
    public bool? OnlyTreHan { get; set; }
    // 08/12/2026: lọc «dự án tôi đang quản lý chấm công» — FE chỉ gửi cờ; BE tự điền UserName từ danh tính (không tin client)
    public bool? ToiQuanLyChamCong { get; set; }
    public string? QLChamCongUser { get; set; }
}
public class GetProjectWorkforceDashboardRequest : GetListQuanLyDuAnRequest
{
    public Guid CurrentUserId { get; set; }
    public Guid? NhanSuId { get; set; }
}

public class MODELProjectWorkforceDashboard
{
    public string ScopeType { get; set; } = string.Empty;
    public Guid EntityId { get; set; }
    public string EntityName { get; set; } = string.Empty;
    public int ProjectCount { get; set; }
    public int PersonCount { get; set; }
    public decimal TotalHours { get; set; }
    public decimal MyHours { get; set; }
    public bool IsMe { get; set; }
    public Guid? PhongBanId { get; set; }
    public string? DepartmentName { get; set; }
    public string? Avatar { get; set; }
    public string? MaxPersonName { get; set; }
    public decimal MaxHours { get; set; }
    public string? MinPersonName { get; set; }
    public decimal MinHours { get; set; }
}
