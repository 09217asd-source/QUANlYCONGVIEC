using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HETHONG_HUONGDAN_PHIENBAN
{
    public Guid Id { get; set; }

    public Guid HuongDanId { get; set; }

    public int SoChinh { get; set; }

    public int SoPhu { get; set; }

    public string LoaiThayDoi { get; set; } = null!;

    public string Ma { get; set; } = null!;

    public string TieuDe { get; set; } = null!;

    public string? Nhom { get; set; }

    public string? ViTri { get; set; }

    public string? TuKhoa { get; set; }

    public string? MoTa { get; set; }

    public int ThuTu { get; set; }

    public string? NoiDung { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public virtual HETHONG_HUONGDAN HuongDan { get; set; } = null!;
}
