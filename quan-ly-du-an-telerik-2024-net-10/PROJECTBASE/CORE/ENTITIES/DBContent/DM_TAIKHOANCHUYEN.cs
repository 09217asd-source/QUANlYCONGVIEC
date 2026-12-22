using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_TAIKHOANCHUYEN
{
    public Guid Id { get; set; }

    public Guid NganHangId { get; set; }

    public string SoTaiKhoan { get; set; } = null!;

    public string ChuTaiKhoan { get; set; } = null!;

    public string TenChiNhanh { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<KT_SAOKE_GIAODICH> KT_SAOKE_GIAODICHes { get; set; } = new List<KT_SAOKE_GIAODICH>();
}
