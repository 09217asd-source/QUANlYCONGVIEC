using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KH_BAOGIA_DONG
{
    public Guid Id { get; set; }

    public Guid BaoGiaId { get; set; }

    public int Dong { get; set; }

    public string? NhomDoanhThu { get; set; }

    public string NoiDung { get; set; } = null!;

    public string? DonViTinh { get; set; }

    public decimal SoLuong { get; set; }

    public decimal DonGia { get; set; }

    public decimal ThanhTien { get; set; }

    public virtual KH_BAOGIum BaoGia { get; set; } = null!;
}
