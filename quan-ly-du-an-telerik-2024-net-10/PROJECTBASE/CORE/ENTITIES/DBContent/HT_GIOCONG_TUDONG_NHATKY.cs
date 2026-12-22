using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HT_GIOCONG_TUDONG_NHATKY
{
    public Guid Id { get; set; }

    public string Loai { get; set; } = null!;

    public string UserName { get; set; } = null!;

    public DateTime ThoiGian { get; set; }

    public DateOnly Ngay { get; set; }

    public Guid DuAnId { get; set; }

    public Guid CongViecId { get; set; }

    public Guid ChiTietId { get; set; }

    public Guid? RefId { get; set; }

    public string? MoTa { get; set; }

    public int SoPhut { get; set; }
}
