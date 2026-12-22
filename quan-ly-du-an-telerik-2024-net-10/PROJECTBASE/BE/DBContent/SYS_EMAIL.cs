using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class SYS_EMAIL
{
    public int Id { get; set; }

    public string Sender { get; set; } = null!;

    public string LayLaiMatKhau { get; set; } = null!;
}
