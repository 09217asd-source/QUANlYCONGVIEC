using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSUCHINHLY
{
    public Guid Id { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? PhongBanId { get; set; }

    public Guid? NhanSuId { get; set; }

    /// <summary>04/12/2026: hệ số OT (CC.OT / NS.OT) theo quy tắc sổ SHSL — null = 1,3</summary>
    public double? HeSoOT { get; set; }

    /// <summary>04/12/2026: hệ số OT ngày chủ nhật — null = 1,3</summary>
    public double? HeSoCN { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
