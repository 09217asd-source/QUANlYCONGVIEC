using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_CHUCDANH
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string TenGoi { get; set; } = null!;

    public Guid? NhomChucDanhId { get; set; }

    public double? HeSo { get; set; }

    public bool IsThoiVu { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
