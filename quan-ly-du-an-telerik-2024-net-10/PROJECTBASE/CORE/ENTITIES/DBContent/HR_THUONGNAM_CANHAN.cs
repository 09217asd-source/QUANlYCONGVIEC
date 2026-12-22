using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_THUONGNAM_CANHAN
{
    public Guid Id { get; set; }

    public Guid QuyId { get; set; }

    public int Nam { get; set; }

    public Guid TaiKhoanId { get; set; }

    public decimal DiemTichLuy { get; set; }

    public decimal TyLe { get; set; }

    public decimal SoTien { get; set; }

    public virtual HR_THUONGNAM_QUY Quy { get; set; } = null!;
}
