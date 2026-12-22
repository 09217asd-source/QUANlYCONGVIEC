using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_LOAICHIPHI
{
    public Guid Id { get; set; }

    public string MaChiPhi { get; set; } = null!;

    public string TenGoi { get; set; } = null!;

    public string DonViTinh { get; set; } = null!;

    public double DonGia { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
