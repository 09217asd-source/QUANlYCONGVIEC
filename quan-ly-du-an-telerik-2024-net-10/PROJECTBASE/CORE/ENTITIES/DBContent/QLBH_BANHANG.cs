using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class QLBH_BANHANG
{
    public Guid Id { get; set; }

    public DateTime NgayBan { get; set; }

    public string NguoiBan { get; set; } = null!;

    public double TongTien { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public double? TongLoiNhuan { get; set; }

    public Guid? DonViId { get; set; }
}
