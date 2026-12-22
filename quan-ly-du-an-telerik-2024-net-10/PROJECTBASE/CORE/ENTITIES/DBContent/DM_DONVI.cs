using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_DONVI
{
    public Guid Id { get; set; }

    public string TenGoi { get; set; } = null!;

    public string? NguoiLienHe { get; set; }

    public string? DienThoai { get; set; }

    public string? Email { get; set; }

    public string? Website { get; set; }

    public string? DiaChi { get; set; }

    public string? MaSoThue { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsDefault { get; set; }

    public string? NguoiDaiDien { get; set; }

    public string? ChucVuDaiDien { get; set; }

    public string? DiaDanh { get; set; }

    public string? KyHieuBaoGia { get; set; }

    public string? LogoUrl { get; set; }

    public virtual ICollection<KH_BAOGIum> KH_BAOGIa { get; set; } = new List<KH_BAOGIum>();

    public virtual ICollection<TAIKHOAN_DONVI> TAIKHOAN_DONVIs { get; set; } = new List<TAIKHOAN_DONVI>();
}
