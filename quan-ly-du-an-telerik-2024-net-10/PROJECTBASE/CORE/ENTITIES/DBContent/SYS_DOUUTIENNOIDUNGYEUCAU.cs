using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class SYS_DOUUTIENNOIDUNGYEUCAU
{
    public int Id { get; set; }

    public string TenGoi { get; set; } = null!;

    public string? Class { get; set; }

    public int? PhanHoiGio { get; set; }

    public int? XuLyGio { get; set; }
}
