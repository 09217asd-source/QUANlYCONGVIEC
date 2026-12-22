using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class CHUYENTRANGTHAI
{
    public Guid Id { get; set; }

    public int? TrangThaiCongViecNguonId { get; set; }

    public int? TrangThaiCongViecDich { get; set; }

    public string? TenChuyenTrangThai { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
