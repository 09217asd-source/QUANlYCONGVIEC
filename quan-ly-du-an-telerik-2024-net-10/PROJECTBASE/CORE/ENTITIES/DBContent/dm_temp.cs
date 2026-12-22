using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class dm_temp
{
    public string MaHang { get; set; } = null!;

    public string? TenHang { get; set; }

    public string? GiaHang { get; set; }

    public string? Dvt { get; set; }

    public Guid? LoaiId { get; set; }
}
