using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_HOSO_CCCD
{
    public Guid Id { get; set; }

    public Guid? DuAnId { get; set; }

    public string? HoTen { get; set; }

    public string? Mat { get; set; }

    public string? TenFile { get; set; }

    public string? DuongDan { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }
}
