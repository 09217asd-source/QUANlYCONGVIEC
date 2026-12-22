using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HT_GIOCONG_TUDONG_LOAI
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string Ten { get; set; } = null!;

    public string Route { get; set; } = null!;

    public int DinhMucPhut { get; set; }

    public bool BatTat { get; set; }

    public int ThuTu { get; set; }

    public string? MoTa { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }
}
