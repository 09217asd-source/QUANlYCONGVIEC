using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAICHINH_QUANLYTHU_CHITIET
{
    public Guid Id { get; set; }

    public Guid PhieuThuId { get; set; }

    /// <summary>
    /// 1: tiền mặt, 2: chuyển khoản
    /// </summary>
    public int? ClientPhuongThucThanhToan { get; set; }

    public string? TaiKhoanNganHang { get; set; }

    public Guid? NganHangId { get; set; }

    public decimal SoTien { get; set; }

    public string? GhiChu { get; set; }

    public string? DienGiai { get; set; }

    public Guid? TKNoId { get; set; }

    public Guid? TKCoId { get; set; }

    public DateTime? NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool? IsDeleted { get; set; }

    public int? STT { get; set; }
}
