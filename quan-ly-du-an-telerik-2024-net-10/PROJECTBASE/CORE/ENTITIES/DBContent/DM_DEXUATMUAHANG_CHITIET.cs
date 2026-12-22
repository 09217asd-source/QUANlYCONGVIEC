using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_DEXUATMUAHANG_CHITIET
{
    public Guid Id { get; set; }

    public Guid DeXuatId { get; set; }

    public int STT { get; set; }

    public Guid? HangHoaId { get; set; }

    public string TenHang { get; set; } = null!;

    public string? QuyCach { get; set; }

    public string? DonViTinh { get; set; }

    public decimal SoLuong { get; set; }

    public decimal DonGia { get; set; }

    public decimal ThueVAT { get; set; }

    public decimal? ThanhTien { get; set; }

    public decimal SoLuongNhan { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DM_DEXUATMUAHANG DeXuat { get; set; } = null!;
}
