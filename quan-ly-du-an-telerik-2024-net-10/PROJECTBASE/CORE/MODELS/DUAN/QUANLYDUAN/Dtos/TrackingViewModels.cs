namespace MODELS.DUAN.QUANLYDUAN.Dtos
{
    public class DuAnTrackingPageVm
    {
        public Guid DuAnId { get; set; }
    }

    public class DuAnTrackingDashboardVm
    {
        public ProjectInfoVm Project { get; set; } = new();
        public ProjectSummaryVm Summary { get; set; } = new();
        public List<ProjectStageVm> Stages { get; set; } = new();
        public List<ProjectTaskVm> Tasks { get; set; } = new();
    }

    public class ProjectInfoVm
    {
        public Guid Id { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public string? ChuDauTu { get; set; }
        public Guid? GiaiDoanDuAnId { get; set; }
        public string? TenGiaiDoanDuAn { get; set; }
        public DateTime? ThoiGianBatDau { get; set; }
        public DateTime? ThoiGianKetThuc { get; set; }
        public DateTime? NgayBatDau { get; set; }
        public DateTime? NgayBanGiao { get; set; }
        public double TienDo { get; set; }
        public double GiaTriHD { get; set; }
        public double TongDuToan { get; set; }
        public double ChiPhiHoSo { get; set; }
        public double ChiPhiTrienKhai { get; set; }
        public double ChiPhiCode { get; set; }
        public string? TenPhanMem { get; set; }
        public string? PhienBan { get; set; }
        public string? SoHopDong { get; set; }
        public string? HopDongSo { get; set; }
        public string? GhiChu { get; set; }
        public string? KhoKhanVuongMac { get; set; }
    }

    public class ProjectSummaryVm
    {
        public int TongCongViec { get; set; }
        public int HoanThanh { get; set; }
        public int ChuaHoanThanh { get; set; }
        public int TreHan { get; set; }
        public double TongGioCongDuKien { get; set; }
        public double TongGioThucTe { get; set; }
        public double TongGioTest { get; set; }
        public double TongThoiGianThucHien { get; set; }
        public int TongCongViecChiTiet { get; set; }
        public int ChiTietHoanThanh { get; set; }
        public int ChiTietChuaHoanThanh { get; set; }
        public double TongGioCongChiTiet { get; set; }
        public double TongWeight { get; set; }
        public double WeightHoanThanh { get; set; }
        public double TyLeHoanThanhTheoWeight { get; set; }
        public int SoTaskBiTraLai { get; set; }
        public int SoTaskBiBlock { get; set; }
        public int SoTaskOT { get; set; }
    }

    public class ProjectStageVm
    {
        public Guid GiaiDoanId { get; set; }
        public string? MaGiaiDoan { get; set; }
        public string? TenGiaiDoan { get; set; }
        public int Sort { get; set; }
        public int TongCongViec { get; set; }
        public int HoanThanh { get; set; }
        public int ChuaHoanThanh { get; set; }
        public int TreHan { get; set; }
        public double GioCongDuKien { get; set; }
        public double GioCongThucTe { get; set; }
        public double TienDoTrungBinh { get; set; }
    }

    public class ProjectTaskVm
    {
        public Guid Id { get; set; }
        public Guid? ParentId { get; set; }
        public string? TenCongViec { get; set; }
        public Guid DuAnId { get; set; }

        public Guid? GiaiDoanId { get; set; }
        public string? TenGiaiDoan { get; set; }
        public int SortGiaiDoan { get; set; }

        public Guid? CongViecGiaiDoanId { get; set; }
        public string? TenCongViecTrongGiaiDoan { get; set; }
        public int SortCongViecTrongGiaiDoan { get; set; }

        public Guid? CongViecLienQuanId { get; set; }
        public string? GhiChu { get; set; }

        public Guid? NguoiThucHienId { get; set; }
        public string? TenNguoiThucHien { get; set; }
        public string? TenPhongBan { get; set; }

        public Guid? NguoiKiemTraId { get; set; }
        public string? TenNguoiKiemTra { get; set; }

        public Guid? AssignTo { get; set; }
        public string? TenAssignTo { get; set; }

        public int TrangThaiId { get; set; }
        public string? TenTrangThai { get; set; }

        public DateTime? DuKienTuNgay { get; set; }
        public DateTime? DuKienDenNgay { get; set; }
        public double GioCongDuKien { get; set; }

        public DateTime? ThucTeTuNgay { get; set; }
        public DateTime? ThucTeDenNgay { get; set; }
        public double SoGioThucTe { get; set; }
        public double ThoiGianTest { get; set; }
        public double TongThoiGianThucHien { get; set; }
        public double TienDo { get; set; }
        public DateTime? NgayHoanThanh { get; set; }
        public double SoGioCong { get; set; }
        public bool IsXacNhan { get; set; }
        public int? IsKeHoach { get; set; }

        public int TongTaskCon { get; set; }
        public int TaskConHoanThanh { get; set; }
        public int TaskConChuaHoanThanh { get; set; }
        public double TongGioCongTaskCon { get; set; }
        public double TongWeight { get; set; }
        public double WeightHoanThanh { get; set; }
        public double TyLeHoanThanhTaskCon { get; set; }
        public int SoTraLai { get; set; }
        public int SoBlocked { get; set; }
        public int SoOT { get; set; }
        public bool IsTreHan { get; set; }
    }

    public class ProjectTaskDetailVm
    {
        public Guid Id { get; set; }
        public Guid CongViecId { get; set; }
        public string? TenCongViec { get; set; }
        public string? TenCongViecCon { get; set; }
        public double SoGioCong { get; set; }
        public DateTime? NgayHoanThanh { get; set; }
        public int TrangThaiId { get; set; }
        public string? TenTrangThai { get; set; }
        public bool IsOT { get; set; }
        public string? LyDoOT { get; set; }
        public double Weight { get; set; }
        public int ReturnCount { get; set; }
        public int Priority { get; set; }
        public bool BlockedFlag { get; set; }
    }

    public class TaskListFilterVm
    {
        public Guid DuAnId { get; set; }
        public Guid? GiaiDoanId { get; set; }
        public int? TrangThaiId { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public string? TextSearch { get; set; }
        public bool? OnlyTreHan { get; set; }
    }

    //daskboard


    public class ProjectAnalyticsDashboardVm
    {
        public ProjectInfoVm Project { get; set; } = new();
        public ProjectSummaryVm Summary { get; set; } = new();

        public List<EmployeeWorkloadVm> EmployeeWorkloads { get; set; } = new();
        public List<ProjectStageAnalyticsVm> StageAnalytics { get; set; } = new();
        public List<ProjectTaskVolumeVm> TopHeavyTasks { get; set; } = new();
        public List<DepartmentWorkloadVm> DepartmentWorkloads { get; set; } = new();

        public List<StatusCountVm> StatusCounts { get; set; } = new();
        public List<DeadlineStatsVm> DeadlineStats { get; set; } = new();
    }


    public class ProjectStageAnalyticsVm
    {
        public Guid? GiaiDoanId { get; set; }
        public string? TenGiaiDoan { get; set; }
        public int TongCongViec { get; set; }
        public int HoanThanh { get; set; }
        public int TreHan { get; set; }
        public double TongGioCongDuKien { get; set; }
        public double TongGioThucTe { get; set; }
        public double TyLeHoanThanh { get; set; }
    }


    public class StatusCountVm
    {
        public int TrangThaiId { get; set; }
        public string? TenTrangThai { get; set; }
        public int SoLuong { get; set; }
    }

    public class DeadlineStatsVm
    {
        public string? Nhom { get; set; } // "Trễ", "Đúng hạn", "Sớm"
        public int SoLuong { get; set; }
    }
    public class EmployeeWorkloadVm
    {
        public Guid? NguoiThucHienId { get; set; }
        public string? TenNguoiThucHien { get; set; }
        public string? TenPhongBan { get; set; }
        public int TongCongViec { get; set; }
        public int HoanThanh { get; set; }
        public int TreHan { get; set; }
        public double TongGioCongDuKien { get; set; }
        public double TongGioThucTe { get; set; }
        public double TyLeHoanThanh { get; set; }
    }

    public class ProjectTaskVolumeVm
    {
        public Guid Id { get; set; }
        public string? TenCongViec { get; set; }
        public string? TenNguoiThucHien { get; set; }
        public string? TenPhongBan { get; set; }
        public string? TenGiaiDoan { get; set; }
        public double GioCongDuKien { get; set; }
        public double SoGioThucTe { get; set; }
        public int TongTaskCon { get; set; }
        public int TaskConHoanThanh { get; set; }
        public bool IsTreHan { get; set; }
        public double TienDo { get; set; }
    }

    public class DepartmentWorkloadVm
    {
        public string? TenPhongBan { get; set; }
        public int TongCongViec { get; set; }
        public int HoanThanh { get; set; }
        public int TreHan { get; set; }
        public double TongGioCongDuKien { get; set; }
        public double TongGioThucTe { get; set; }
    }
}