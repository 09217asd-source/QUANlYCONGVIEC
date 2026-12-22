using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUANLYTHANHTOANTAMUNG_CHUNGTU
{
    public Guid Id { get; set; }

    public Guid? LienKetId { get; set; }

    public Guid? ChungTuId { get; set; }
}
