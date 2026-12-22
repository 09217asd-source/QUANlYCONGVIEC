using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_NGACHLUONG
{
    public Guid Id { get; set; }

    public string MaNgach { get; set; } = null!;

    public string TenNgach { get; set; } = null!;

    public string? GhiChu { get; set; }

    public int? ThuTu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
