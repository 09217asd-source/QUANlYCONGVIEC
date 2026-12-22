using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DM_THANGBANG_LUONG_VTVL
{
    public Guid Id { get; set; }

    public string MaVTVL { get; set; } = null!;

    public string TenVTVL { get; set; } = null!;

    public int ThuTu { get; set; }

    public decimal MucTangMoiBac { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public decimal? Bac1 { get; set; }

    public int SoBacLuong { get; set; }

    public int SoNamXetNangBac { get; set; }

    public virtual ICollection<HR_DM_THANGBANG_LUONG_BAC> HR_DM_THANGBANG_LUONG_BACs { get; set; } = new List<HR_DM_THANGBANG_LUONG_BAC>();
}
