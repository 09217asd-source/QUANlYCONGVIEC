using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUYTRINHDUAN_CHITIET
{
    public Guid Id { get; set; }

    public Guid QuyTrinhDuAnId { get; set; }

    public Guid GiaiDoanId { get; set; }

    public int? STT { get; set; }
}
