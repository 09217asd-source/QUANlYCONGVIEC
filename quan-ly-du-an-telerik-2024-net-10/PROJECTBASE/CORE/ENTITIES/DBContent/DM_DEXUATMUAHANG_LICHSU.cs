using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_DEXUATMUAHANG_LICHSU
{
    public Guid Id { get; set; }

    public Guid DeXuatId { get; set; }

    public DateTime NgayTao { get; set; }

    public string Action { get; set; } = null!;

    public bool? IsTrangThai { get; set; }

    public Guid? NguoiThaoTacId { get; set; }

    public Guid? NguoiNhanId { get; set; }

    public string? LyDoTraVe { get; set; }

    public virtual DM_DEXUATMUAHANG DeXuat { get; set; } = null!;
}
