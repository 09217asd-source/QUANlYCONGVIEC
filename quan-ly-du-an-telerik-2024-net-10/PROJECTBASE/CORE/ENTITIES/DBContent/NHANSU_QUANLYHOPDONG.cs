using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_QUANLYHOPDONG
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public string SoHopDong { get; set; } = null!;

    public Guid LoaiHopDongId { get; set; }

    public DateTime NgayHopDong { get; set; }

    public DateTime HD_TuNgay { get; set; }

    public DateTime? HD_DenNgay { get; set; }

    public double? LuongHopDong { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
