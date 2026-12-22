using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HT_GIOCONG_TUDONG_CAUHINH
{
    public int Id { get; set; }

    public bool BatTat { get; set; }

    public Guid? DuAnMacDinhId { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }
}
