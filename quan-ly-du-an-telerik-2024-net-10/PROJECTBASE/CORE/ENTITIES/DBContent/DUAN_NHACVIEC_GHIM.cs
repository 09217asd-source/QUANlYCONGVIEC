using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_NHACVIEC_GHIM
{
    public Guid Id { get; set; }

    public Guid CongViecId { get; set; }

    public Guid UserId { get; set; }

    public DateTime NgayTao { get; set; }
}
