using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CHAT_LUU
{
    public Guid Id { get; set; }

    public Guid NguoiId { get; set; }

    public Guid TinId { get; set; }

    public DateTime NgayTao { get; set; }
}
