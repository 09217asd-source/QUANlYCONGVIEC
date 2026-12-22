using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_EXT
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string? TieuDe { get; set; }

    public byte[] Ext1 { get; set; } = null!;

    public byte[] Ext2 { get; set; } = null!;

    public byte[] Ext3 { get; set; } = null!;

    public byte[] Ext4 { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDeleted { get; set; }
}
