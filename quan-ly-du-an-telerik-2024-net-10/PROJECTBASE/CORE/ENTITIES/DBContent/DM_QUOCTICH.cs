using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUOCTICH
{
    public int Id { get; set; }

    public string TenGoi { get; set; } = null!;

    public string TenNuoc_TiengViet { get; set; } = null!;

    public string TenNuoc_TiengAnh { get; set; } = null!;

    public string KhuVuc { get; set; } = null!;

    public string? MoTa { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public int? IntOrder { get; set; }

    public bool? IsDefault { get; set; }
}
