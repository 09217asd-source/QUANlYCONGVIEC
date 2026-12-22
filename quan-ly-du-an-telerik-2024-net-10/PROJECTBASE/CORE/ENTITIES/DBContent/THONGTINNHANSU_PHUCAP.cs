using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class THONGTINNHANSU_PHUCAP
{
    public Guid Id { get; set; }

    public Guid? NhanSuId { get; set; }

    public string? TenPhuCap { get; set; }

    public double? SoTien { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
