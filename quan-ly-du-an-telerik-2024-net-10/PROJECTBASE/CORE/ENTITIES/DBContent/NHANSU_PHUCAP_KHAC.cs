using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_PHUCAP_KHAC
{
    public Guid Id { get; set; }

    public DateTime? NgayThucHien { get; set; }

    public long IsDinhKy { get; set; }

    public DateTime? TuNgay { get; set; }

    public DateTime? DenNgay { get; set; }

    public Guid LoaiPhuCapId { get; set; }

    public string NoiDung { get; set; } = null!;

    public double ThanhTien { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
