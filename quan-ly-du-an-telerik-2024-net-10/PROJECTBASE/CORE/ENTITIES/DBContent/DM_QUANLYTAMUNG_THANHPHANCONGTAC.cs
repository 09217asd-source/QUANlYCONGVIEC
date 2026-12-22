using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUANLYTAMUNG_THANHPHANCONGTAC
{
    public Guid Id { get; set; }

    public Guid NguoiCongTacId { get; set; }

    public Guid? LienKetId { get; set; }
}
