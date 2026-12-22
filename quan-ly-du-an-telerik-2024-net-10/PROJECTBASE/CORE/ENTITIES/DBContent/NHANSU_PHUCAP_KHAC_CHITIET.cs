using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_PHUCAP_KHAC_CHITIET
{
    public Guid Id { get; set; }

    public Guid PhuCapKhacId { get; set; }

    public Guid NhanSuId { get; set; }

    public double SoTien { get; set; }

    public bool IsThue { get; set; }

    public double? PhanTramThue { get; set; }

    public double? TienThue { get; set; }

    public double ThanhTienSauThue { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
