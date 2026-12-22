using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class CHINHLY_DULIEUCHAMCONG
{
    public Guid Id { get; set; }

    public Guid? NhanSuId { get; set; }

    public string MaNhanSu { get; set; } = null!;

    public DateTime Ngay { get; set; }

    public DateTime? GioVao { get; set; }

    public DateTime? GioRa { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }

    public string? CCCD { get; set; }
}
