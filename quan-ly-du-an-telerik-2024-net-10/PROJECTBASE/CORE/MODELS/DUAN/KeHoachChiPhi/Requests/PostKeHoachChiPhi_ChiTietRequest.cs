using System;

namespace MODELS.DUAN.KeHoachChiPhi.Requests
{
    public class PostKeHoachChiPhi_ChiTietRequest
    {
        public Guid? Id { get; set; }
        public Guid NhomViecId { get; set; }
        public string? TenNhomViec { get; set; }
        public string? MaNhomViec { get; set; }
        public string NoiDungChi { get; set; } = null!;
        /// <summary>
        /// 1. Theo nhân sự: Số nhân sự * đơn giá mỗi người
        /// 2. Theo khối lượng: Khối lượng * Đơn giá mỗi đơn vị
        /// 3. Khoản cố định: Nhập trực tiếp
        /// </summary>
        public int CachTinhId { get; set; }
        public int? SoNhanSu { get; set; }
        public double? KhoiLuong { get; set; }
        public string? DVT { get; set; }
        public double? SoLuong { get; set; }
        public double? ThoiGian { get; set; }
        public string? DonViThoiGian { get; set; }
        public double? DonGia { get; set; }
        public double ThanhTien { get; set; }
        public string? GhiChu { get; set; }
        public int? NhomViecSort { get; set; }
        public string? NhomViecGroupKey { get; set; }
        public int STT { get; set; }
        public bool IsDauRa { get; set; }
        public int HeSoQuyDoi { get; set; } = 1;
    }
}
