using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_KYNANG
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public Guid KyNangId { get; set; }

    public int CapDo { get; set; }

    public double? SoNamKinhNghiem { get; set; }

    public string? ChungChi { get; set; }

    public DateOnly? NgayDanhGia { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DM_KYNANG KyNang { get; set; } = null!;

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
