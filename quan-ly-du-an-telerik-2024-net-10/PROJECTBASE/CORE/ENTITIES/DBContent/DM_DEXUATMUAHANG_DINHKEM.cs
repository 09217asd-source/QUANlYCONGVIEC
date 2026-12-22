using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_DEXUATMUAHANG_DINHKEM
{
    public Guid Id { get; set; }

    public Guid DeXuatId { get; set; }

    public Guid? BaoGiaId { get; set; }

    public string TenTapTin { get; set; } = null!;

    public string? MoRong { get; set; }

    public double? DoLon { get; set; }

    public string URL { get; set; } = null!;

    public virtual DM_DEXUATMUAHANG_BAOGIum? BaoGia { get; set; }

    public virtual DM_DEXUATMUAHANG DeXuat { get; set; } = null!;
}
