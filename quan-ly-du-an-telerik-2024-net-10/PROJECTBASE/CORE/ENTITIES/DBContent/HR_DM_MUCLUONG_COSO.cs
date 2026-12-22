using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DM_MUCLUONG_COSO
{
    public Guid Id { get; set; }

    public DateOnly TuNgay { get; set; }

    public DateOnly? DenNgay { get; set; }

    public decimal MucLuongCoSo { get; set; }

    public string? CanCuPhapLy { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
