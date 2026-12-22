using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_BAOCAOCONGTAC
{
    public Guid Id { get; set; }

    public Guid LienKetId { get; set; }

    public DateTime ThoiGian { get; set; }

    public string NoiDung { get; set; } = null!;

    public string? GhiChu { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
