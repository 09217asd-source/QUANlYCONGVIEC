using System;

namespace MODELS.DUAN.KeHoachChiPhi.Dtos
{
    public class MODELKeHoachChiPhi_ChiTiet
    {
        public Guid Id { get; set; }
        public Guid KeHoachId { get; set; }
        public Guid NhomViecId { get; set; }
        public string? TenNhomViec { get; set; }
        public string? MaNhomViec { get; set; }
        public string NoiDungChi { get; set; } = null!;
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
