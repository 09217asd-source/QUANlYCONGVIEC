using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_DAUTHAU_TEP
{
    public Guid Id { get; set; }

    public Guid RefId { get; set; }

    public string RefType { get; set; } = null!;

    public string? TenTep { get; set; }

    public string? LoaiTep { get; set; }

    public long? KichThuoc { get; set; }

    public string? DuongDan { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public bool IsDeleted { get; set; }
}
