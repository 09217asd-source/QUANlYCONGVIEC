using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT_MOITRUONG
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string TenMayChu { get; set; } = null!;

    public string DiaChiIP { get; set; } = null!;

    public string CauHinh { get; set; } = null!;

    public string PhanMemCaiDat { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
