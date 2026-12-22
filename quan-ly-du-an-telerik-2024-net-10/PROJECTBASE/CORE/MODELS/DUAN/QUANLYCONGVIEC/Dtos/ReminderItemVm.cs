namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class ReminderItemVm
    {
        public Guid CongViecId { get; set; }
        public string TenCongViec { get; set; } = "";
        public string TenDuAn { get; set; } = "";
        public string TenGiaiDoan { get; set; } = "";
        public string NguoiThucHien { get; set; } = "";
        public string NguoiKiemTra { get; set; } = "";
        public string TrangThai { get; set; } = "";
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public int SoNgayTre { get; set; }
        public int SoLoi { get; set; }
        public string LoaiNhac { get; set; } = "";
        public string MucDo { get; set; } = "info";
        public bool DaGhim { get; set; }
        public string UrlChiTiet { get; set; } = "";
    }
    public class ReminderDashboardVm
    {
        public int TongCanNhac { get; set; }
        public int TongQuaHan { get; set; }
        public int TongHomNay { get; set; }
        public int TongBaNgayToi { get; set; }
        public int TongChoDuyet { get; set; }
        public int TongLoiCanXuLy { get; set; }

        public List<ReminderItemVm> QuaHanItems { get; set; } = new();
        public List<ReminderItemVm> HomNayItems { get; set; } = new();
        public List<ReminderItemVm> BaNgayToiItems { get; set; } = new();
        public List<ReminderItemVm> ChoDuyetItems { get; set; } = new();
        public List<ReminderItemVm> LoiItems { get; set; } = new();
        public List<ReminderItemVm> TimelineItems { get; set; } = new();
    }
    public class ReminderChartItemVm
    {
        public string Nhom { get; set; } = "";
        public int SoLuong { get; set; }
    }
    public class ReminderHeatmapItemVm
    {
        public DateTime Ngay { get; set; }
        public int SoLuong { get; set; }
    }

    public class ReminderLeaderWidgetVm
    {
        public string Ten { get; set; } = "";
        public int SoLuong { get; set; }
        public string Loai { get; set; } = "";
    }

    public class ReminderAdvancedDashboardVm
    {
        public ReminderDashboardVm Summary { get; set; } = new();
        public List<ReminderItemVm> AllItems { get; set; } = new();
        public List<ReminderChartItemVm> ChartItems { get; set; } = new();
        public List<ReminderHeatmapItemVm> HeatmapItems { get; set; } = new();
        public List<ReminderLeaderWidgetVm> LeaderWidgets { get; set; } = new();
        public bool IsLeader { get; set; }
    }

    public class PinToggleResult
    {
        public bool IsPinned { get; set; }
    }

}
