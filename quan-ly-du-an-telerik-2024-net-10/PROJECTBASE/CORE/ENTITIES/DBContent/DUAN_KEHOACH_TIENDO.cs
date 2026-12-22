using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_KEHOACH_TIENDO
{
    public Guid Id { get; set; }

    public Guid KeHoachId { get; set; }

    public int STT { get; set; }

    public string NoiDungCongViec { get; set; } = null!;

    public string? DVT { get; set; }

    public double? SoLuong { get; set; }

    public double? TocDo { get; set; }

    public double? SoTram { get; set; }

    public double? SoNgay { get; set; }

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
