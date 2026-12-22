using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_DANHGIA_CAUHINH
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string? Ten { get; set; }

    public int PhienBan { get; set; }

    public DateOnly HieuLucTu { get; set; }

    public string ThamSoJson { get; set; } = null!;

    public string? GhiChu { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }
}
