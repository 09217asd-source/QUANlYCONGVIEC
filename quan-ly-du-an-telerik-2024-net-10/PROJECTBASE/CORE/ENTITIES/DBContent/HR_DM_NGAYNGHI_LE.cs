using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DM_NGAYNGHI_LE
{
    public Guid Id { get; set; }

    public DateOnly Ngay { get; set; }

    public string TenNgay { get; set; } = null!;

    public int LoaiNgay { get; set; }

    public int Nam { get; set; }

    public string? GhiChu { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }
}
