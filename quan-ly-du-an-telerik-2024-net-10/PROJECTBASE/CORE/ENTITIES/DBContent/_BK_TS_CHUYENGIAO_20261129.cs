using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class _BK_TS_CHUYENGIAO_20261129
{
    public Guid Id { get; set; }

    public Guid TaiSanId { get; set; }

    public Guid NguoiQuanLyId { get; set; }

    public bool IsXacNhan { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayGiao { get; set; }
}
