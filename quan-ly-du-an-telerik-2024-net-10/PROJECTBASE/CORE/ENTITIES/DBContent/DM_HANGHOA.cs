using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_HANGHOA
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string TenGoi { get; set; } = null!;

    public double DonGiaBan { get; set; }

    public string DonViTinh { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public string? GhiChu { get; set; }

    public Guid? LoaiHangHoaId { get; set; }

    public Guid? NhaCungCapId { get; set; }

    public Guid? HangSanXuatId { get; set; }

    public int? NuocSanXuatId { get; set; }

    public Guid? DonViId { get; set; }

    public string? MaHangKhoa { get; set; }

    public string? CauHinh { get; set; }
}
