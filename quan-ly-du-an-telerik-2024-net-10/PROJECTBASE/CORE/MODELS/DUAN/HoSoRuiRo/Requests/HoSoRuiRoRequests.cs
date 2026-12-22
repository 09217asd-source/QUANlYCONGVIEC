using MODELS.BASE;
using System;

namespace MODELS.DUAN.HoSoRuiRo.Requests
{
    // ParentId = DuAnId cho cả hồ sơ pháp lý / nhật ký / rủi ro
    public class GetByDuAnRequest : BaseRequest
    {
        public Guid ParentId { get; set; }
    }

    public class DeleteHoSoRuiRoRequest : BaseRequest
    {
        public Guid Id { get; set; }
    }

    public class HoSoPhapLyRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public int? LoaiHoSo { get; set; }
        public string TenHoSo { get; set; } = null!;
        public string? SoVanBan { get; set; }
        public DateTime? NgayBanHanh { get; set; }
        public string? CoQuanBanHanh { get; set; }
        public DateTime? NgayHieuLuc { get; set; }
        public DateTime? NgayHetHan { get; set; }
        public int? TrangThai { get; set; }
        public string? GhiChu { get; set; }
    }

    public class NhatKyRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? DuToanHangMucId { get; set; }
        public DateTime? Ngay { get; set; }
        public string? ThoiTiet { get; set; }
        public int? SoNhanLuc { get; set; }
        public string? ThietBi { get; set; }
        public string? NoiDungThucHien { get; set; }
        public double? KhoiLuongThucHien { get; set; }
        public string? VanDe { get; set; }
        public string? NguoiGhi { get; set; }
        public int? TrangThai { get; set; }
        public string? GhiChu { get; set; }
    }

    public class RuiRoRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public int? Loai { get; set; }
        public string MoTa { get; set; } = null!;
        public int? KhaNang { get; set; }
        public int? MucDoAnhHuong { get; set; }
        public int? MucDoUuTien { get; set; }
        public string? BienPhap { get; set; }
        public Guid? NguoiPhuTrachId { get; set; }
        public DateTime? NgayPhatHien { get; set; }
        public DateTime? HanXuLy { get; set; }
        public int? TrangThai { get; set; }
        public string? GhiChu { get; set; }
    }
}
