using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_LICHSU_PHAPLUAT
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public DateTime? ThoiGian { get; set; }

    public string? CoQuanXuLy { get; set; }

    public string? HinhThucXuLy { get; set; }

    public string? NoiThiHanhAn { get; set; }

    public string? MoTa { get; set; }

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
