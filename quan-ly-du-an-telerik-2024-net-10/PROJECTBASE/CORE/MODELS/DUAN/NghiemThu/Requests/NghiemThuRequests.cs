using MODELS.BASE;
using System;

namespace MODELS.DUAN.NghiemThu.Requests
{
    // Lấy danh sách con theo cha: ParentId = DuAnId (phiếu NT) / NghiemThuId (chi tiết)
    public class GetNghiemThuByParentRequest : BaseRequest
    {
        public Guid ParentId { get; set; }
    }

    // Xóa 1 bản ghi (soft-delete)
    public class DeleteNghiemThuRequest : BaseRequest
    {
        public Guid Id { get; set; }
    }

    public class NghiemThuRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? HopDongId { get; set; }
        public Guid? DotThanhToanId { get; set; }
        public string? SoBienBan { get; set; }
        public string? TenDot { get; set; }
        public DateTime? NgayNghiemThu { get; set; }
        public double? TongGiaTri { get; set; }
        public int? TrangThai { get; set; }
        public string? GhiChu { get; set; }
    }

    public class NghiemThuChiTietRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid NghiemThuId { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? DuToanHangMucId { get; set; }
        public string? NoiDungCongViec { get; set; }
        public string? DVT { get; set; }
        public double? KhoiLuongHopDong { get; set; }
        public double? KhoiLuongLuyKeTruoc { get; set; }
        public double? KhoiLuongKyNay { get; set; }
        public double? DonGia { get; set; }
        public double? ThanhTienKyNay { get; set; }
        public string? GhiChu { get; set; }
    }
}
