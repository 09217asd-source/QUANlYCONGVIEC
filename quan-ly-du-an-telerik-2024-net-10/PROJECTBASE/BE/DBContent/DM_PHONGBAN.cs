using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DM_PHONGBAN
{
    public Guid Id { get; set; }

    public Guid DonViId { get; set; }

    public string? Ma { get; set; }

    public string TenGoi { get; set; } = null!;

    public DateTime? NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public int? SoLuongDinhBien { get; set; }

    public virtual DM_DONVI DonVi { get; set; } = null!;

    public virtual ICollection<TAIKHOAN> TAIKHOANs { get; set; } = new List<TAIKHOAN>();

    public virtual ICollection<THONGTINNHANSU> THONGTINNHANSUs { get; set; } = new List<THONGTINNHANSU>();

    public virtual ICollection<THONGTINTAISAN> THONGTINTAISANs { get; set; } = new List<THONGTINTAISAN>();
}
