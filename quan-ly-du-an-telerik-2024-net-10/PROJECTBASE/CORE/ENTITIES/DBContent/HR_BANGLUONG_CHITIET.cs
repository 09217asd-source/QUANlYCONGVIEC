using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_BANGLUONG_CHITIET
{
    public Guid Id { get; set; }

    public Guid BangLuongId { get; set; }

    public string Loai { get; set; } = null!;

    public string MaKhoan { get; set; } = null!;

    public string TenKhoan { get; set; } = null!;

    public decimal? SoLuong { get; set; }

    public decimal? DonGia { get; set; }

    public decimal SoTien { get; set; }

    public int ThuTu { get; set; }

    public string? GhiChu { get; set; }
}
