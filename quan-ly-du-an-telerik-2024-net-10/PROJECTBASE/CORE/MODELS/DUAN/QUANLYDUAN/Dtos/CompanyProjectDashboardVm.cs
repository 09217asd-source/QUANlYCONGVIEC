namespace MODELS.DUAN.QUANLYDUAN.Dtos
{
    public class CompanyProjectDashboardVm
    {
        public CompanyDashboardOverviewVm Overview { get; set; } = new();
        public List<CompanyDashboardProjectVm> Projects { get; set; } = new();
        public List<CompanyDashboardStageVm> Stages { get; set; } = new();
        public List<CompanyDashboardMemberVm> Members { get; set; } = new();
        public List<CompanyDashboardRiskVm> Risks { get; set; } = new();
        public List<CompanyDashboardTrendVm> Trends { get; set; } = new();
    }

    public class CompanyDashboardOverviewVm
    {
        public int TongDuAn { get; set; }
        public int DuAnDangCoDuLieu { get; set; }
        public int TongSoCongViec { get; set; }
        public int SoCongViecHoanThanh { get; set; }
        public int SoDangThucHien { get; set; }
        public int SoQuaHan { get; set; }
        public int SoChoDuyet { get; set; }
        public int TongSoLoi { get; set; }
        public decimal TongThu { get; set; }
        public decimal TongChi { get; set; }
        public decimal LoiNhuanTamTinh { get; set; }
        public decimal TienDoBinhQuan { get; set; }
        public decimal TyLeDungHanBinhQuan { get; set; }
        public decimal HealthScoreBinhQuan { get; set; }
        public int SoDuAnNguyCo { get; set; }
        public int SoDuAnCanChuY { get; set; }
        public int SoDuAnTot { get; set; }
    }

    public class CompanyDashboardProjectVm
    {
        public Guid DuAnId { get; set; }
        public string MaDuAn { get; set; }
        public string TenDuAn { get; set; }
        public string ChuDauTu { get; set; }
        public string TenNguoiChuTri { get; set; }

        public int TongSoCongViec { get; set; }
        public int SoCongViecHoanThanh { get; set; }
        public int SoDangThucHien { get; set; }
        public int SoQuaHan { get; set; }
        public int SoChoDuyet { get; set; }
        public int SoCongViecCoLoi { get; set; }
        public int TongSoLoi { get; set; }
        public int TongBlocked { get; set; }

        public double TongGioCongDuKien { get; set; }
        public double TongSoGioThucTe { get; set; }

        public decimal TongThu { get; set; }
        public decimal TongChi { get; set; }
        public decimal LoiNhuanTamTinh { get; set; }

        public decimal TyLeHoanThanh { get; set; }
        public decimal TyLeDungHan { get; set; }
        public decimal TyLeLoi { get; set; }
        public decimal HealthScore { get; set; }
        public string XepLoai { get; set; }
    }

    public class CompanyDashboardStageVm
    {
        public Guid GiaiDoanId { get; set; }
        public string TenGiaiDoan { get; set; }
        public int TongSoCongViec { get; set; }
        public int SoCongViecHoanThanh { get; set; }
        public int SoQuaHan { get; set; }
        public int SoChoDuyet { get; set; }
        public int SoCongViecCoLoi { get; set; }
        public int TongSoLoi { get; set; }
        public double TongGioCongDuKien { get; set; }
        public double TongSoGioThucTe { get; set; }
        public decimal TyLeHoanThanh { get; set; }
        public decimal TyLeDungHan { get; set; }
    }

    public class CompanyDashboardMemberVm
    {
        public Guid? NhanSuId { get; set; }
        public string TenNhanSu { get; set; }

        public int TongSoCongViec { get; set; }
        public int SoHoanThanh { get; set; }
        public int SoQuaHan { get; set; }
        public int SoChoDuyet { get; set; }
        public int SoCongViecCoLoi { get; set; }
        public int TongSoLoi { get; set; }
        public double TongGioCongDuKien { get; set; }
        public double TongSoGioThucTe { get; set; }
        public int SoDangMo { get; set; }

        public decimal TyLeHoanThanh { get; set; }
        public decimal TyLeDungHan { get; set; }
        public decimal TaiHienTai { get; set; }
        public decimal DiemDanhGia { get; set; }
    }

    public class CompanyDashboardRiskVm
    {
        public Guid DuAnId { get; set; }
        public string TenDuAn { get; set; }

        public Guid CongViecId { get; set; }
        public string TenCongViec { get; set; }

        public Guid? GiaiDoanId { get; set; }
        public string TenGiaiDoan { get; set; }

        public Guid? AssignTo { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public string TenNguoiPhuTrach { get; set; }

        public DateTime? DuKienDenNgay { get; set; }
        public int TrangThaiId { get; set; }

        public int SoLoi { get; set; }
        public int SoBlocked { get; set; }
        public int TongReturnCount { get; set; }

        public double SoGioThucTe { get; set; }
        public double GioCongDuKien { get; set; }

        public decimal DiemRuiRo { get; set; }
        public string LyDoRuiRo { get; set; }
    }

    public class CompanyDashboardTrendVm
    {
        public string Thang { get; set; }
        public int SoTask { get; set; }
        public int SoHoanThanh { get; set; }
        public int SoQuaHan { get; set; }
        public double SoGioThucTe { get; set; }
    }
}