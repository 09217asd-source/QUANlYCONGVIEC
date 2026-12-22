using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CONGTHUC_LUONG
{
    public Guid Id { get; set; }

    public string MaCongThuc { get; set; } = null!;

    public string TenCongThuc { get; set; } = null!;

    public int LoaiCongThuc { get; set; }

    public DateOnly TuNgay { get; set; }

    public DateOnly? DenNgay { get; set; }

    public bool IsMacDinh { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
