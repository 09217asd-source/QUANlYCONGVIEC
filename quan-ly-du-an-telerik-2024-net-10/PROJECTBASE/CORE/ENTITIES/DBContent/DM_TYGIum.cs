using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_TYGIum
{
    public Guid Id { get; set; }

    public string MaTienTe { get; set; } = null!;

    public DateOnly NgayApDung { get; set; }

    public double TyGia { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public bool IsDeleted { get; set; }
}
