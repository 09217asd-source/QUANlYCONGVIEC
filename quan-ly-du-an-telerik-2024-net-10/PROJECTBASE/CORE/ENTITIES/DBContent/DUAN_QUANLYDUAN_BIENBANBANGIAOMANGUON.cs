using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public DateTime? ThoiGian { get; set; }

    public string? DiaDiem { get; set; }

    public string? DiaChi { get; set; }

    public string? CongViec { get; set; }

    public string? DanhSachSanPhamBanGiao { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
