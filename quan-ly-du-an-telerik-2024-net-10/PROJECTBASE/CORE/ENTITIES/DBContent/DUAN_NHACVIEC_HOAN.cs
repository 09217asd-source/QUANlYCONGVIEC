using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_NHACVIEC_HOAN
{
    public Guid Id { get; set; }

    public Guid CongViecId { get; set; }

    public Guid UserId { get; set; }

    public string? LoaiNhac { get; set; }

    public DateTime NhacLaiLuc { get; set; }

    public bool DaXuLy { get; set; }

    public DateTime NgayTao { get; set; }
}
