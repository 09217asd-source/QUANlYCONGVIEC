using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_RUIRO
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public int? Loai { get; set; }

    public string MoTa { get; set; } = null!;

    public int? KhaNang { get; set; }

    public int? MucDoAnhHuong { get; set; }

    public int? MucDoUuTien { get; set; }

    public string? BienPhap { get; set; }

    public Guid? NguoiPhuTrachId { get; set; }

    public DateTime? NgayPhatHien { get; set; }

    public DateTime? HanXuLy { get; set; }

    public int? TrangThai { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
