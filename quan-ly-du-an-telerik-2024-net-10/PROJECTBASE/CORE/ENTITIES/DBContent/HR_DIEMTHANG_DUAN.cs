using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DIEMTHANG_DUAN
{
    public Guid DiemThangId { get; set; }

    public Guid DuAnId { get; set; }

    public decimal GioCong { get; set; }

    public decimal DiemTichLuy { get; set; }

    public virtual HR_DIEMTHANG DiemThang { get; set; } = null!;
}
