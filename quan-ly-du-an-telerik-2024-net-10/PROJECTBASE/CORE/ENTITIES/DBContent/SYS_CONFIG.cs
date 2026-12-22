using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class SYS_CONFIG
{
    public Guid Id { get; set; }

    public string Email { get; set; } = null!;

    public string Password { get; set; } = null!;

    public string Host { get; set; } = null!;

    public int Port { get; set; }

    public int? NgayNhapViecToiDa { get; set; }
}
