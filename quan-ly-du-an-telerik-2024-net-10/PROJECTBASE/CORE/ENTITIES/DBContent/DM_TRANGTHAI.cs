using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_TRANGTHAI
{
    public int Id { get; set; }

    public string TenTrangThai { get; set; } = null!;

    public string? MaMau { get; set; }

    public int? ThuTu { get; set; }

    public bool IsActive { get; set; }
}
