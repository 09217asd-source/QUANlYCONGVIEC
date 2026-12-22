using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYVANBAN
{
    public Guid Id { get; set; }

    public string? SoVanBan { get; set; }

    public Guid? LoaiVanBanId { get; set; }

    public Guid? DuAnId { get; set; }

    public string? CoQuanPhatHanh { get; set; }

    public string? NoiDung { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool isActived { get; set; }

    public bool isDeleted { get; set; }

    public DateTime? NgayNhan { get; set; }

    public DateTime? NgayPhatHanh { get; set; }

    public Guid? DonViId { get; set; }
}
