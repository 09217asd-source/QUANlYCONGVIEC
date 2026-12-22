using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_DANHGIA_KY
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string LoaiKy { get; set; } = null!;

    public DateOnly TuNgay { get; set; }

    public DateOnly DenNgay { get; set; }

    public Guid? DuAnId { get; set; }

    public byte TrangThai { get; set; }

    public DateOnly? HanPhucKhao { get; set; }

    public string? GhiChu { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgayChot { get; set; }

    public string? NguoiChot { get; set; }

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }
}
