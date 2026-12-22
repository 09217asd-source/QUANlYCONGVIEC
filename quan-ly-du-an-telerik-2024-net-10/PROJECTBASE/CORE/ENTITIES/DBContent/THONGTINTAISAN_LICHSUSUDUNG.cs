using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class THONGTINTAISAN_LICHSUSUDUNG
{
    public Guid Id { get; set; }

    public Guid TaiSanId { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? NoiLamViecId { get; set; }

    public DateTime NgayApDung { get; set; }
}
