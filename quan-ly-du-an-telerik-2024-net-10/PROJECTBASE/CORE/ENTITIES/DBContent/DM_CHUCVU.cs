using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_CHUCVU
{
    public Guid Id { get; set; }

    public string MaChucVu { get; set; } = null!;

    public string TenChucVu { get; set; } = null!;

    public int CapDo { get; set; }

    public bool? IsLeader { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? ThangBangLuongVTVLId { get; set; }

    public virtual ICollection<HR_QUATRINH_BACLUONG> HR_QUATRINH_BACLUONGs { get; set; } = new List<HR_QUATRINH_BACLUONG>();
}
