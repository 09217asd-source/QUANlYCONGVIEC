using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUYTRINHDUAN
{
    public Guid Id { get; set; }

    public string MaQuyTrinh { get; set; } = null!;

    public string TenQuyTrinh { get; set; } = null!;

    public string? GhiChu { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgayTao { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiXoa { get; set; }

    public DateTime? NgayXoa { get; set; }

    public bool IsDeleted { get; set; }
}
