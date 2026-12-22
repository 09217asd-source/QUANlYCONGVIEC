using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_KEHOACHVON
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public int? Nam { get; set; }

    public string? NguonVon { get; set; }

    public double? SoVonKeHoach { get; set; }

    public double? SoVonDaBoTri { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<DUAN_QUANLYDUAN_GIAINGAN> DUAN_QUANLYDUAN_GIAINGANs { get; set; } = new List<DUAN_QUANLYDUAN_GIAINGAN>();

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
