using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DM_CHINHSACH_NGAYCONG
{
    public Guid Id { get; set; }

    public string MaChinhSach { get; set; } = null!;

    public string TenChinhSach { get; set; } = null!;

    public int LoaiChinhSach { get; set; }

    public decimal Thu2 { get; set; }

    public decimal Thu3 { get; set; }

    public decimal Thu4 { get; set; }

    public decimal Thu5 { get; set; }

    public decimal Thu6 { get; set; }

    public decimal Thu7 { get; set; }

    public decimal ChuNhat { get; set; }

    public bool IsDefault { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }
}
