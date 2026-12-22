using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DUAN_QUYTHUONG_CAUHINH
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string CauHinhMa { get; set; } = null!;

    public decimal? TyLeTrichRieng { get; set; }

    public DateOnly HieuLucTu { get; set; }

    public string? GhiChu { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }
}
