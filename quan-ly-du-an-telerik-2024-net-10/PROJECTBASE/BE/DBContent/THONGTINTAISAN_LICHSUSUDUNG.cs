using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class THONGTINTAISAN_LICHSUSUDUNG
{
    public Guid Id { get; set; }

    public Guid TaiSanId { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? NoiLamViecId { get; set; }

    public DateTime NgayApDung { get; set; }

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }

    public virtual THONGTINTAISAN TaiSan { get; set; } = null!;
}
