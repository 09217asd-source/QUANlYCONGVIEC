using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_DIENBIENCHUCDANH
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public Guid ChucDanhId { get; set; }

    public double HeSoDienBien { get; set; }

    public DateTime? NgayApDung { get; set; }

    public DateTime? NgayBatDau { get; set; }

    public DateTime? NgayKetThuc { get; set; }

    public bool IsChucDanhChinh { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
