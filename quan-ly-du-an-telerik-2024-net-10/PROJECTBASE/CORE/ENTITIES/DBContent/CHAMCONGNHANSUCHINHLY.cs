using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class CHAMCONGNHANSUCHINHLY
{
    public Guid Id { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? PhongBanId { get; set; }

    public Guid? NhanSuId { get; set; }

    public Guid? NoiLamViecId { get; set; }

    public DateTime? NgayChamCong { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
