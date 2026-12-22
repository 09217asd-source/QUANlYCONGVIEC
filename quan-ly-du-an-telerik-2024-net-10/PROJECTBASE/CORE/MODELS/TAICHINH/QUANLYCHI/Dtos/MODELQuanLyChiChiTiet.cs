using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUANLYCHI.Dtos
{
    public class MODELQuanLyChiChiTiet
    {
        public Guid Id { get; set; }
        public Guid PhieuChiId { get; set; }
        public int? STT { get; set; }
        public string? NoiDungChiPhi { get; set; }
        public Guid? DonViTinhId { get; set; }
        public string? DonViTinhText { get; set; }
        public double? KhoiLuong { get; set; }
        public double? DonGia { get; set; }
        public decimal SoTien { get; set; } // Thành tiền trước thuế
        public double? PhanTramThueVAT { get; set; }
        public double? TienThueVAT { get; set; }
        public double? ThanhTienSauThue { get; set; }
        public string? GhiChu { get; set; }

        // Các trường cũ tương thích ngược (nếu có dùng)
        public int? ClientPhuongThucThanhToan { get; set; }
        public string ClientPhuongThucThanhToanAsText { get; set; } = string.Empty;
        public string? TaiKhoanNganHang { get; set; }
        public Guid? NganHangId { get; set; }
        public string? NganHang { get; set; } = string.Empty;
    }
}
