using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_PHUCAP_COMTRUA_CHITIET
{
    public Guid Id { get; set; }

    public Guid PhuCapId { get; set; }

    public int Nam { get; set; }

    public int PhuCap { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
