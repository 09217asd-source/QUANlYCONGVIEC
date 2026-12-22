using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HETHONG_HUONGDAN
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string TieuDe { get; set; } = null!;

    public string? Nhom { get; set; }

    public string? ViTri { get; set; }

    public string? TuKhoa { get; set; }

    public string? MoTa { get; set; }

    public int ThuTu { get; set; }

    public string? NoiDung { get; set; }

    public int SoChinh { get; set; }

    public int SoPhu { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<HETHONG_HUONGDAN_PHIENBAN> HETHONG_HUONGDAN_PHIENBANs { get; set; } = new List<HETHONG_HUONGDAN_PHIENBAN>();
}
