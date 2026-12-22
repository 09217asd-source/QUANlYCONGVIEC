using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class CHAMCONG
{
    public Guid Id { get; set; }

    public Guid NhanVienId { get; set; }

    public DateTime NgayThang { get; set; }

    public Guid CaLamViecId { get; set; }

    public DateTime? GioVao { get; set; }

    public DateTime? GioRa { get; set; }

    public decimal? LAT { get; set; }

    public decimal? LON { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }

    public decimal? LAT_RA { get; set; }

    public decimal? LON_RA { get; set; }

    public bool IsChamCongTaiHienTruong { get; set; }
}
