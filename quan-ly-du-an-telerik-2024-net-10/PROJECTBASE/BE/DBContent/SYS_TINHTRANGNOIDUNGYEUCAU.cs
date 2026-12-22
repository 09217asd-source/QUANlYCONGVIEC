using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class SYS_TINHTRANGNOIDUNGYEUCAU
{
    public int Id { get; set; }

    public string TenGoi { get; set; } = null!;

    public string? Class { get; set; }
}
