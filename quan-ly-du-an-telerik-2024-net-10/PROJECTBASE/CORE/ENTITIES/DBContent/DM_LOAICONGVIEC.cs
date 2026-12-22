using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_LOAICONGVIEC
{
    public Guid Id { get; set; }

    public string TenGoi { get; set; } = null!;

    public string? GhiChu { get; set; }

    public string? MoTa { get; set; }

    public int? ThuTuUuTien { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsActived { get; set; }

    public string? Ma { get; set; }
}
