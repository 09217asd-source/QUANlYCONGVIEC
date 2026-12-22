using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_PHULUCHD
{
    public Guid Id { get; set; }

    public Guid HopDongId { get; set; }

    public Guid DuAnId { get; set; }

    public string? SoPhuLuc { get; set; }

    public DateTime? NgayKy { get; set; }

    public string? NoiDung { get; set; }

    public double? GiaTriThayDoi { get; set; }

    public int? SoNgayThayDoi { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN_HOPDONG HopDong { get; set; } = null!;
}
