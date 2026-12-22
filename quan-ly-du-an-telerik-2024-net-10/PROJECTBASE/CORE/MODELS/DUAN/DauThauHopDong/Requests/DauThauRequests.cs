using MODELS.BASE;
using System;

namespace MODELS.DUAN.DauThauHopDong.Requests
{
    // Lấy danh sách con theo cha: ParentId = DuAnId (gói thầu) / GoiThauId (hợp đồng) / HopDongId (phụ lục, đợt TT)
    public class GetDauThauByParentRequest : BaseRequest
    {
        public Guid ParentId { get; set; }
    }

    // Xóa 1 bản ghi (soft-delete)
    public class DeleteDauThauRequest : BaseRequest
    {
        public Guid Id { get; set; }
    }

    public class GoiThauRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public string? MaGoiThau { get; set; }
        public string TenGoiThau { get; set; } = null!;
        public int? LoaiMuaSam { get; set; }
        public int? HinhThucLuaChon { get; set; }
        public double? GiaGoiThau { get; set; }
        public string? NguonVon { get; set; }
        public int? TrangThai { get; set; }
        public DateTime? NgayMoiThau { get; set; }
        public DateTime? NgayDongThau { get; set; }
        public DateTime? NgayChonThau { get; set; }
        public DateTime? NgayKyHD { get; set; }
        public int? SoNhaThauNop { get; set; }
        public string? GhiChu { get; set; }
    }

    public class HopDongRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? GoiThauId { get; set; }
        public string? SoHopDong { get; set; }
        public string? TenHopDong { get; set; }
        public Guid? LoaiHopDongId { get; set; }
        public string? NhaThau { get; set; }
        public Guid? NhaThauId { get; set; }
        public double? GiaTriHopDong { get; set; }
        public DateTime? NgayKy { get; set; }
        public DateTime? HieuLuc_TuNgay { get; set; }
        public DateTime? HieuLuc_DenNgay { get; set; }
        public DateTime? BaoHanh_TuNgay { get; set; }
        public DateTime? BaoHanh_DenNgay { get; set; }
        public int? TrangThai { get; set; }
        public string? GhiChu { get; set; }
        // Mô hình tính phí (phase8): 1 Time & Material · 2 Cố định theo mốc · 3 Trọn gói/thu trước · 4 Thuê bao; DonGiaGio cho T&M
        public byte? LoaiTinhPhi { get; set; }
        public decimal? DonGiaGio { get; set; }
        // Thuê bao định kỳ (giai đoạn 2): chu kỳ xuất HĐ (tháng) + giá trị mỗi kỳ → MRR/ARR, nhắc xuất HĐ
        public int? ChuKyThueBaoThang { get; set; }
        public double? GiaTriMoiKy { get; set; }
        public double? SoGioGoi { get; set; }   // gói giờ hỗ trợ trả trước (phase 11)
    }

    public class PhuLucRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid HopDongId { get; set; }
        public Guid DuAnId { get; set; }
        public string? SoPhuLuc { get; set; }
        public DateTime? NgayKy { get; set; }
        public string? NoiDung { get; set; }
        public double? GiaTriThayDoi { get; set; }
        public int? SoNgayThayDoi { get; set; }
        public string? GhiChu { get; set; }
    }

    public class DotThanhToanRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid HopDongId { get; set; }
        public Guid DuAnId { get; set; }
        public int? SoDot { get; set; }
        public string? TenDot { get; set; }
        public string? MocDieuKien { get; set; }
        public double? TyLePhanTram { get; set; }
        public double? SoTien { get; set; }
        public DateTime? NgayDuKien { get; set; }
        public DateTime? NgayThucTe { get; set; }
        public DateTime? NgayNghiemThu { get; set; }   // mốc nghiệm thu → doanh thu P&L, nhắc xuất HĐ, Gantt
        public bool DaThanhToan { get; set; }
        public Guid? DeNghiThanhToanId { get; set; }
        public string? GhiChu { get; set; }
    }
}
