using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_LUONG_NGUOIKY
{
    public Guid Id { get; set; }

    public string VaiTro { get; set; } = null!;

    public string HoTen { get; set; } = null!;

    public string? ChucDanh { get; set; }

    public DateOnly NgayHieuLuc { get; set; }

    public string? GhiChu { get; set; }

    public bool IsActive { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public Guid? NhanSuId { get; set; }

    public virtual THONGTINNHANSU? NhanSu { get; set; }
}
