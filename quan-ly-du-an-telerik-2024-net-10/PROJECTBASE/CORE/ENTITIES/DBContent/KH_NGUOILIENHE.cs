using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KH_NGUOILIENHE
{
    public Guid Id { get; set; }

    public Guid ChuDauTuId { get; set; }

    public string HoTen { get; set; } = null!;

    public string? ChucVu { get; set; }

    public string? DienThoai { get; set; }

    public string? Email { get; set; }

    public DateOnly? NgaySinh { get; set; }

    public bool IsChinh { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DM_CHUDAUTU ChuDauTu { get; set; } = null!;

    public virtual ICollection<KH_CHAMSOC> KH_CHAMSOCs { get; set; } = new List<KH_CHAMSOC>();

    public virtual ICollection<KH_COHOI> KH_COHOIs { get; set; } = new List<KH_COHOI>();
}
