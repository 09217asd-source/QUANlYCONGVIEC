using MODELS.BASE;
using System;

namespace MODELS.DUAN.DuToan.Requests
{
    // Lấy danh sách con theo cha: ParentId = DuAnId (dự toán) / DuToanId (hạng mục)
    public class GetDuToanByParentRequest : BaseRequest
    {
        public Guid ParentId { get; set; }
    }

    // Xóa 1 bản ghi (soft-delete)
    public class DeleteDuToanRequest : BaseRequest
    {
        public Guid Id { get; set; }
    }

    public class DuToanRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? GoiThauId { get; set; }
        public string? SoHieu { get; set; }
        public string TenDuToan { get; set; } = null!;
        public int? LoaiDuToan { get; set; }
        public double? TongGiaTri { get; set; }
        public int? TrangThai { get; set; }
        public DateTime? NgayLap { get; set; }
        public string? GhiChu { get; set; }
    }

    public class DuToanHangMucRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuToanId { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? ParentId { get; set; }
        public string? STT { get; set; }
        public string? MaHieu { get; set; }
        public string NoiDungCongViec { get; set; } = null!;
        public string? DVT { get; set; }
        public double? KhoiLuong { get; set; }
        public double? DonGiaVatLieu { get; set; }
        public double? DonGiaNhanCong { get; set; }
        public double? DonGiaMay { get; set; }
        public double? DonGia { get; set; }
        public double? ThanhTien { get; set; }
        public bool IsNhom { get; set; }
        public string? GhiChu { get; set; }
    }
}
