using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_NHACVIEC_DAXEM
{
    public Guid CongViecId { get; set; }

    public Guid NguoiDungId { get; set; }

    public DateOnly NgayDuKien { get; set; }

    public DateTime XemLuc { get; set; }
}
