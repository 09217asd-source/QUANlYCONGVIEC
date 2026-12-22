using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CHAT_TV
{
    public Guid Id { get; set; }

    public Guid PhongId { get; set; }

    public Guid NguoiId { get; set; }

    public DateTime? DaDocLuc { get; set; }

    public bool IsDeleted { get; set; }
}
