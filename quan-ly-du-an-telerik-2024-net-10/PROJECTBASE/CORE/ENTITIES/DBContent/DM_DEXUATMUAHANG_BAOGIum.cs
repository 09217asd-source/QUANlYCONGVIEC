using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_DEXUATMUAHANG_BAOGIum
{
    public Guid Id { get; set; }

    public Guid DeXuatId { get; set; }

    public Guid? NhaCungCapId { get; set; }

    public string TenNhaCungCap { get; set; } = null!;

    public decimal TongTien { get; set; }

    public int? SoNgayGiao { get; set; }

    public string? BaoHanh { get; set; }

    public DateOnly? HieuLucDen { get; set; }

    public bool IsChon { get; set; }

    public string? LyDoChon { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<DM_DEXUATMUAHANG_DINHKEM> DM_DEXUATMUAHANG_DINHKEMs { get; set; } = new List<DM_DEXUATMUAHANG_DINHKEM>();

    public virtual DM_DEXUATMUAHANG DeXuat { get; set; } = null!;
}
