using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KT_TAIKHOAN
{
    public Guid Id { get; set; }

    public string CheDo { get; set; } = null!;

    public string SoHieu { get; set; } = null!;

    public string Ten { get; set; } = null!;

    public int CapTK { get; set; }

    public string? SoHieuCha { get; set; }

    public string? LoaiTK { get; set; }

    public string? TinhChat { get; set; }

    public bool IsTongHop { get; set; }

    public string? GhiChu { get; set; }

    public bool IsDeleted { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }
}
