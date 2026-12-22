using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_CHUCDANH_LUONG
{
    public Guid Id { get; set; }

    public string MaChucDanh { get; set; } = null!;

    public string TenChucDanh { get; set; } = null!;

    public decimal PhoneAllowance { get; set; }

    public decimal StationeryAllowance { get; set; }

    public decimal FuelAllowance { get; set; }

    public decimal TravelAllowance { get; set; }

    public decimal KpiMin { get; set; }

    public decimal KpiMax { get; set; }

    public int SortOrder { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }
}
