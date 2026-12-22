using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum
{
    public Guid Id { get; set; }

    public Guid QuyTrinhId { get; set; }

    public Guid UserId { get; set; }

    public int Level { get; set; }

    public int VaiTroId { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsDefaultTruongPhong { get; set; }
}
