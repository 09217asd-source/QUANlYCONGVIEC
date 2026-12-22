using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAICHINH_QUANLYCHI_CHITIET
{
    public Guid Id { get; set; }

    public Guid PhieuChiId { get; set; }

    public int? ClientPhuongThucThanhToan { get; set; }

    public string? TaiKhoanNganHang { get; set; }

    public Guid? NganHangId { get; set; }

    public int? STT { get; set; }

    public string? NoiDungChiPhi { get; set; }

    public string? DonViTinh { get; set; }

    public double? KhoiLuong { get; set; }

    public double? DonGia { get; set; }

    public decimal SoTien { get; set; }

    public double? PhanTramThueVAT { get; set; }

    public double? TienThueVAT { get; set; }

    public double? ThanhTienSauThue { get; set; }

    public string? GhiChu { get; set; }

    public DateTime? NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
