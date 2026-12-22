using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DANGKYLICHCONGTAC_THANHPHAN
{
    public Guid Id { get; set; }

    public Guid LienKetID { get; set; }

    public Guid ThanhPhanId { get; set; }

    public virtual DANGKYLICHCONGTAC LienKet { get; set; } = null!;

    public virtual TAIKHOAN ThanhPhan { get; set; } = null!;
}
