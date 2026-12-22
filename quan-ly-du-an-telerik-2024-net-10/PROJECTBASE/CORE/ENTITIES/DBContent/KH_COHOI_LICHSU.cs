using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KH_COHOI_LICHSU
{
    public Guid Id { get; set; }

    public Guid CoHoiId { get; set; }

    public int? TuGiaiDoanId { get; set; }

    public int DenGiaiDoanId { get; set; }

    public decimal? GiaTriDuKien { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public string? GhiChu { get; set; }

    public virtual KH_COHOI CoHoi { get; set; } = null!;
}
