using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_TIENDO_PHUTHUOC
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid TienDoId { get; set; }

    public Guid TienDoTruocId { get; set; }

    public int LoaiPhuThuoc { get; set; }

    public double? DoTreNgay { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;

    public virtual DUAN_QUANLYDUAN_TIENDO TienDo { get; set; } = null!;

    public virtual DUAN_QUANLYDUAN_TIENDO TienDoTruoc { get; set; } = null!;
}
