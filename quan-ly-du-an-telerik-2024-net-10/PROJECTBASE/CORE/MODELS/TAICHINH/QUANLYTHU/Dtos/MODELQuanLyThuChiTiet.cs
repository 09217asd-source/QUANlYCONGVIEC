using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUANLYTHU.Dtos;
public class MODELQuanLyThuChiTiet
{
    public Guid Id { get; set; }
    public Guid PhieuThuId { get; set; }
    /// <summary>
    /// 1: tiền mặt, 2: chuyển khoản
    /// </summary>
    [UIHint("ClientPhuongThucThanhToan")]
    [Required(ErrorMessage = "Phương thức thanh toán bắt buộc chọn")]
    public int? ClientPhuongThucThanhToan { get; set; }
    public string ClientPhuongThucThanhToanAsText { get; set; } = string.Empty;
    public string? TaiKhoanNganHang { get; set; }
    [UIHint("ClientNganHang")]
    public Guid? NganHangId { get; set; }
    public string? NganHang { get; set; } = string.Empty;
    [UIHint("Money")]
    public decimal SoTien { get; set; }
    public string? GhiChu { get; set; }
}
