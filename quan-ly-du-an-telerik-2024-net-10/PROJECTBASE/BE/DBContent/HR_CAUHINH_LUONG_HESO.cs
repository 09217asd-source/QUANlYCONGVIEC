using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_CAUHINH_LUONG_HESO
{
    public Guid Id { get; set; }

    public Guid CauHinhLuongId { get; set; }

    public string MaHeSo { get; set; } = null!;

    public string TenHeSo { get; set; } = null!;

    public string? NhomHeSo { get; set; }

    public decimal? GiaTri { get; set; }

    public int? ThuTu { get; set; }

    public string? GhiChu { get; set; }

    public DateTime? NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? ChucVuId { get; set; }

    public virtual DM_CHUCVU? ChucVu { get; set; }
}
