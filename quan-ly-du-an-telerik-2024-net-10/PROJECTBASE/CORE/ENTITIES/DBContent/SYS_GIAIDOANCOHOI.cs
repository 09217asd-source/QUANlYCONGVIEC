using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class SYS_GIAIDOANCOHOI
{
    public int Id { get; set; }

    public string TenGoi { get; set; } = null!;

    public byte XacSuat { get; set; }

    public byte KetQua { get; set; }

    public int ThuTu { get; set; }

    public virtual ICollection<KH_COHOI> KH_COHOIs { get; set; } = new List<KH_COHOI>();
}
