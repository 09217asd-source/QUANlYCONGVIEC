using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CHAT_PHONG
{
    public Guid Id { get; set; }

    public string? Ten { get; set; }

    public bool Nhom { get; set; }

    public string? PhongBan { get; set; }

    public Guid? ChuId { get; set; }

    public DateTime NgayTao { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? GhimTinId { get; set; }
}
