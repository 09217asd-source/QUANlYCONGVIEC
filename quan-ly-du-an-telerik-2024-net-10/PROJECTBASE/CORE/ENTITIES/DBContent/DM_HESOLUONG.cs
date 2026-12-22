using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_HESOLUONG
{
    public Guid Id { get; set; }

    public Guid ChucDanhId { get; set; }

    public string MaNgach { get; set; } = null!;

    public double BacLuong { get; set; }

    public double? HeSoLuong { get; set; }

    public bool BacCuoi { get; set; }

    public double? PhanTramThamNien_BatDau { get; set; }

    public double? PhanTramThamNien_Nam { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
