using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_CHIPHI_DINHKY
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public int LoaiChiPhi { get; set; }

    public string TenChiPhi { get; set; } = null!;

    public string? NhaCungCap { get; set; }

    public string MaTienTe { get; set; } = null!;

    public double SoTienNguyenTe { get; set; }

    public double? TyGia { get; set; }

    public int ChuKyThang { get; set; }

    public DateOnly TuNgay { get; set; }

    public DateOnly? DenNgay { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
