using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DM_CHUCVU
{
    public Guid Id { get; set; }

    public string MaChucVu { get; set; } = null!;

    public string TenChucVu { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public int CapDo { get; set; }

    public bool? IsLeader { get; set; }

    public Guid? ThangBangLuongVTVLId { get; set; }

    public virtual ICollection<HR_CAUHINH_LUONG_HESO> HR_CAUHINH_LUONG_HESOs { get; set; } = new List<HR_CAUHINH_LUONG_HESO>();

    public virtual ICollection<HR_DM_PHUCAP_DINHMUC> HR_DM_PHUCAP_DINHMUCs { get; set; } = new List<HR_DM_PHUCAP_DINHMUC>();

    public virtual ICollection<HR_QUATRINH_BACLUONG> HR_QUATRINH_BACLUONGs { get; set; } = new List<HR_QUATRINH_BACLUONG>();

    public virtual ICollection<THONGTINNHANSU> THONGTINNHANSUs { get; set; } = new List<THONGTINNHANSU>();
}
