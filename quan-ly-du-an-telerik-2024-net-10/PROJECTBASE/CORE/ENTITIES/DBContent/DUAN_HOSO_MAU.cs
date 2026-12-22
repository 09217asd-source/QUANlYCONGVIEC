using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_HOSO_MAU
{
    public Guid Id { get; set; }

    public string Nhom { get; set; } = null!;

    public string Ten { get; set; } = null!;

    public string? PhienBan { get; set; }

    public string? MoTa { get; set; }

    public string? NoiDung { get; set; }

    public int? ThuTu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
