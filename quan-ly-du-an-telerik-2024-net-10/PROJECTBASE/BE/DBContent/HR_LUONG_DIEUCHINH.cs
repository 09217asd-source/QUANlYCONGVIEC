using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_LUONG_DIEUCHINH
{
    public int Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public string TenChiTieu { get; set; } = null!;

    public decimal? GiaTriGoc { get; set; }

    public decimal? GiaTriDieuChinh { get; set; }

    public string? LyDo { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgayTao { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgaySua { get; set; }

    public bool IsDeleted { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
