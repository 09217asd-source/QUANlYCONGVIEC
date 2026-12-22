using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_DUTOAN
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? GoiThauId { get; set; }

    public string? SoHieu { get; set; }

    public string TenDuToan { get; set; } = null!;

    public int? LoaiDuToan { get; set; }

    public double? TongGiaTri { get; set; }

    public int? TrangThai { get; set; }

    public DateTime? NgayLap { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<DUAN_QUANLYDUAN_DUTOAN_HANGMUC> DUAN_QUANLYDUAN_DUTOAN_HANGMUCs { get; set; } = new List<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>();

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
