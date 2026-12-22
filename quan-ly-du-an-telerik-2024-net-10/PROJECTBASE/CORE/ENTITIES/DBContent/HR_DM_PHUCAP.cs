using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DM_PHUCAP
{
    public Guid Id { get; set; }

    public string MaPhuCap { get; set; } = null!;

    public string TenPhuCap { get; set; } = null!;

    public int? LoaiPhuCap { get; set; }

    public string? GhiChu { get; set; }

    public int? ThuTu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<HR_DM_PHUCAP_DINHMUC> HR_DM_PHUCAP_DINHMUCs { get; set; } = new List<HR_DM_PHUCAP_DINHMUC>();
}
