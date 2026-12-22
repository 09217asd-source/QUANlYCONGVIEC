using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DM_THANGBANG_LUONG_BAC
{
    public Guid Id { get; set; }

    public Guid VTVLId { get; set; }

    public string TenBac { get; set; } = null!;

    public int ThuTuBac { get; set; }

    public decimal GiaTriBac { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual HR_DM_THANGBANG_LUONG_VTVL VTVL { get; set; } = null!;
}
