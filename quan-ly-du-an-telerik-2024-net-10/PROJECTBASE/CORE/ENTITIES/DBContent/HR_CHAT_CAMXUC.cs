using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CHAT_CAMXUC
{
    public Guid Id { get; set; }

    public Guid TinId { get; set; }

    public Guid NguoiId { get; set; }

    public string Ky { get; set; } = null!;

    public DateTime NgayTao { get; set; }
}
