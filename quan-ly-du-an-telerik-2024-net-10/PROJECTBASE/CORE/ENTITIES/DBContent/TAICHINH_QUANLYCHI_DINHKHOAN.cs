using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAICHINH_QUANLYCHI_DINHKHOAN
{
    public Guid Id { get; set; }

    public Guid PhieuChiId { get; set; }

    public int STT { get; set; }

    public Guid TaiKhoanNoId { get; set; }

    public Guid TaiKhoanCoId { get; set; }

    public double SoTien { get; set; }

    public string? DienGiai { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
