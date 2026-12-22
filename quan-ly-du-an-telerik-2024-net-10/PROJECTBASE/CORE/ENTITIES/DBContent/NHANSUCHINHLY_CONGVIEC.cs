using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSUCHINHLY_CONGVIEC
{
    public Guid Id { get; set; }

    public Guid? NhanSuChinhLyId { get; set; }

    public Guid? CongViecId { get; set; }

    public double? MucCong { get; set; }

    public DateTime? NgayApDung { get; set; }

    public string? DinhMuc { get; set; }

    public double? DonVi { get; set; }

    public double? DonVi_GioCong { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
