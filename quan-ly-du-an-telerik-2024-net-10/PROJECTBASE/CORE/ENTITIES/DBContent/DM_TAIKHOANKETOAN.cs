using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_TAIKHOANKETOAN
{
    public Guid Id { get; set; }

    /// <summary>
    /// VD: 111, 1111, 642, 6427 (Unique)
    /// </summary>
    public string MaTaiKhoan { get; set; } = null!;

    public string TenTaiKhoan { get; set; } = null!;

    public Guid? ParentId { get; set; }

    public string? MoTa { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
