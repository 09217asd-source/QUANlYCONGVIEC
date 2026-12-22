using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DM_CHUDAUTU
{
    public Guid Id { get; set; }

    public string MaToChuc { get; set; } = null!;

    public string TenToChuc { get; set; } = null!;

    public string? MaSoThue { get; set; }

    public string? DiaChi { get; set; }

    public string? Email { get; set; }

    public string? SoTaiKhoan { get; set; }

    public Guid? NganHangId { get; set; }

    public string? NguoiLienHe { get; set; }

    public string? SoLienHe { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? TinhThanhId { get; set; }
}
