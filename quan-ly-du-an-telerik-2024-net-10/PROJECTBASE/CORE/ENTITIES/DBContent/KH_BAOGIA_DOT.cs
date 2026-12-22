using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KH_BAOGIA_DOT
{
    public Guid Id { get; set; }

    public Guid BaoGiaId { get; set; }

    public int SoDot { get; set; }

    public string TenDot { get; set; } = null!;

    public string? MocDieuKien { get; set; }

    public decimal TyLePhanTram { get; set; }

    public int? SoNgaySauKy { get; set; }

    public virtual KH_BAOGIum BaoGia { get; set; } = null!;
}
