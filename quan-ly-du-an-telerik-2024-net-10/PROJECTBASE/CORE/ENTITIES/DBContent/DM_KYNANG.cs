using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_KYNANG
{
    public Guid Id { get; set; }

    public string MaKyNang { get; set; } = null!;

    public string TenKyNang { get; set; } = null!;

    public string? NhomKyNang { get; set; }

    public int? ThuTu { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public virtual ICollection<NHANSU_KYNANG> NHANSU_KYNANGs { get; set; } = new List<NHANSU_KYNANG>();
}
