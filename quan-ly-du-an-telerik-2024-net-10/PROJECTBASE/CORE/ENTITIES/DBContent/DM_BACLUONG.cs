using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_BACLUONG
{
    public Guid Id { get; set; }

    public Guid? ChucVuId { get; set; }

    public int BacLuong { get; set; }

    public decimal HeSoLuong { get; set; }

    public int SoThangXetNang { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? NgachLuongId { get; set; }

    public string? MaBacLuong { get; set; }

    public string? TenBacLuong { get; set; }

    public DateOnly? TuNgay { get; set; }

    public DateOnly? DenNgay { get; set; }

    public int? ThuTu { get; set; }

    public string? TenGoi { get; set; }

    public decimal? MucLuong { get; set; }

    public int? LoaiLuong { get; set; }
}
