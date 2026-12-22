using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CHAT_TIN
{
    public Guid Id { get; set; }

    public Guid PhongId { get; set; }

    public Guid NguoiId { get; set; }

    public string? Chu { get; set; }

    public DateTime Luc { get; set; }

    public bool ThuHoi { get; set; }

    public bool DaSua { get; set; }

    public Guid? TraLoiId { get; set; }

    public bool IsDeleted { get; set; }

    public string? ChuyenTu { get; set; }
}
