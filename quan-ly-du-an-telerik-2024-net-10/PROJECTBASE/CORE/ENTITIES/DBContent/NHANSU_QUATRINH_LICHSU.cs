using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_QUATRINH_LICHSU
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public DateTime? TuNgay { get; set; }

    public DateTime? DenNgay { get; set; }

    public string? NoiDungSuKien { get; set; }

    public string? DiaDiemCoQuanLienQuan { get; set; }

    public string? ToChucLienQuan { get; set; }

    public string? MoTa { get; set; }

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
