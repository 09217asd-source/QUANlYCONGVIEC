using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUANLYTAMUNG_CHITIET
{
    public Guid Id { get; set; }

    public Guid? QuanLyTamUngId { get; set; }

    public string? DonViTinh { get; set; }

    public int? SoLuong { get; set; }

    public double? DonGia { get; set; }

    public double? ThanhTien { get; set; }

    public string? GhiChu { get; set; }

    public string? NoiDung { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }
}
