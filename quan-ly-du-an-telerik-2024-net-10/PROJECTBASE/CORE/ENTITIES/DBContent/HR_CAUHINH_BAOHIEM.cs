using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CAUHINH_BAOHIEM
{
    public Guid Id { get; set; }

    public DateOnly TuNgay { get; set; }

    public DateOnly? DenNgay { get; set; }

    public decimal TyLeBhxhNld { get; set; }

    public decimal TyLeBhxhDv { get; set; }

    public decimal TyLeBhytNld { get; set; }

    public decimal TyLeBhytDv { get; set; }

    public decimal TyLeBhtnNld { get; set; }

    public decimal TyLeBhtnDv { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public decimal? TyLeKpcdDv { get; set; }

    public decimal TyLeBhKhauTru { get; set; }
}
