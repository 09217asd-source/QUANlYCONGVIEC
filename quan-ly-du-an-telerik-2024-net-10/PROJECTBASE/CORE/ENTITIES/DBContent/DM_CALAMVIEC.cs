using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_CALAMVIEC
{
    public Guid Id { get; set; }

    public string TenCa { get; set; } = null!;

    public TimeOnly? ThoiGianBatDau { get; set; }

    public TimeOnly? ThoiGianKetThuc { get; set; }

    public string? GhiChu { get; set; }

    public string? KyHieu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsNoiBo { get; set; }
}
