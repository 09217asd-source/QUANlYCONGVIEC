using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_PHUCAP_KY
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public decimal SoTien { get; set; }

    public string? LoaiPhuCap { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDeleted { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
