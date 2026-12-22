using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_CHUDAUTU_GOP
{
    public Guid Id { get; set; }

    public Guid IdCu { get; set; }

    public Guid IdMoi { get; set; }

    public string? TenCu { get; set; }

    public string? LyDo { get; set; }

    public int SoThamChieu { get; set; }

    public string NguoiGop { get; set; } = null!;

    public DateTime NgayGop { get; set; }
}
