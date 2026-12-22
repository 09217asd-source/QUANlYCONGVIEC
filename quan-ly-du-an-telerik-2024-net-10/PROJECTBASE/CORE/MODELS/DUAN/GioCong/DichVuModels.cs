using System;

namespace MODELS.DUAN.DICHVU
{
    /* Giai đoạn 2 (30/11/2026): Heatmap nguồn lực · Helpdesk SLA · Thuê bao MRR/ARR — SP phase10_giaidoan2_*.sql */
    public class HeatmapRequest { public DateTime TuNgay { get; set; } public int SoTuan { get; set; } = 12; public Guid? PhongBanId { get; set; } public Guid? DuAnId { get; set; } public Guid? KyNangId { get; set; } public int? CapToiThieu { get; set; } }
    public class MODELHeatmapO
    {
        public Guid TaiKhoanId { get; set; }
        public string? HoTen { get; set; }
        public string? UserName { get; set; }
        public string? PhongBan { get; set; }
        public DateTime Tuan { get; set; }
        public double GioKeHoach { get; set; }
        public double GioThucTe { get; set; }
        public int SoViec { get; set; }
    }

    public class HelpdeskRequest { public DateTime? TuNgay { get; set; } public DateTime? DenNgay { get; set; } public Guid? DuAnId { get; set; } }
    public class HelpdeskIdRequest { public Guid Id { get; set; } }
    // Phase 21: dòng hàng đợi hỗ trợ + khách hàng (DM_CHUDAUTU dùng chung, theo dự án) — gắn ở C#, không đổi kết quả SP
    public class MODELHelpdeskDongKH : MODELHelpdeskDong { public Guid? ChuDauTuId { get; set; } public string? KhachHang { get; set; } }
    public class MODELHelpdeskDong
    {
        public Guid Id { get; set; }
        public Guid? DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public string? PhanHe { get; set; }
        public string? NoiDung { get; set; }
        public DateTime NgayYeuCau { get; set; }
        public int DoUuTienId { get; set; }
        public string? TenDoUuTien { get; set; }
        public int TinhTrangId { get; set; }
        public string? TenTinhTrang { get; set; }
        public DateTime? NgayPhanHoi { get; set; }
        public string? KenhTiepNhan { get; set; }
        public string? PhongBan { get; set; }
        public string? NguoiYeuCau { get; set; }
        public string? NguoiXuLy { get; set; }
        public DateTime HanPhanHoi { get; set; }
        public DateTime HanXuLy { get; set; }
        public DateTime? NgayDong { get; set; }
        public bool DangMo { get; set; }
        public string? TrangThaiSla { get; set; }
        public int? ConLaiPhut { get; set; }
        public bool? PhanHoiDung { get; set; }
        public Guid? CongViecId { get; set; }
        public string? TenTrangThaiCV { get; set; }
        public string? NguoiThucHienCV { get; set; }
        public double GioDaGhi { get; set; }
    }
    // Phase 11: tạo công việc từ yêu cầu hỗ trợ (DUAN_QUANLYCONGVIEC.YeuCauId) + gói giờ hợp đồng
    public class TaoCongViecTuYeuCauRequest { public Guid YeuCauId { get; set; } public Guid? NguoiThucHienId { get; set; } public double? GioCongDuKien { get; set; } public DateTime? DenNgay { get; set; } }
    public class GoiGioRequest { public Guid? DuAnId { get; set; } }
    public class MODELGoiGio
    {
        public Guid HopDongId { get; set; }
        public string? SoHopDong { get; set; }
        public string? TenHopDong { get; set; }
        public Guid DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public double SoGioGoi { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public double DaDung { get; set; }
        public double ConLai { get; set; }
        public double? TyLe { get; set; }
        public int SoYeuCau { get; set; }
    }
    public class MODELSoDong { public int SoDong { get; set; } }

    public class ThueBaoRequest { public DateTime? DenThang { get; set; } }
    public class MODELThueBaoDong
    {
        public string Loai { get; set; } = "";
        public string? Thang { get; set; }
        public double? MRR { get; set; }
        public double? ARR { get; set; }
        public int? SoHD { get; set; }
        public double? MRRMoi { get; set; }
        public double? MRRMat { get; set; }
        public int? SoMoi { get; set; }
        public int? SoRoi { get; set; }
        public Guid? HopDongId { get; set; }
        public string? SoHopDong { get; set; }
        public string? TenHopDong { get; set; }
        public string? KhachHang { get; set; }
        public string? TenDuAn { get; set; }
        public int? ChuKyThang { get; set; }
        public double? GiaTriMoiKy { get; set; }
        public DateTime? NgayXuatHDKeTiep { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public string? TrangThai { get; set; }
    }
}
