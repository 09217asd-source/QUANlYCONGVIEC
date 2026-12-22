using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class vw_HETHONG_HUONGDAN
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

    public string? PhienBan { get; set; }

    public string? GhiChu { get; set; }

    public DateTime? NgayCapNhat { get; set; }

    public string? NguoiCapNhat { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsActived { get; set; }

    public int? SoPhienBan { get; set; }
}
