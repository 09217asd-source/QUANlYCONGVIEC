using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_NHACUNGCAP
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string? TenGoi { get; set; }

    public string? ViTri { get; set; }

    public string? SoDienThoai { get; set; }

    public string? TenNguoiLienHe { get; set; }

    public string? Web { get; set; }

    public string? DiaChi { get; set; }

    public string? GhiChu { get; set; }

    public string? MaSoThue { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
