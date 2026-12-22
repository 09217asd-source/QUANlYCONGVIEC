using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_GOITHAU
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string? MaGoiThau { get; set; }

    public string TenGoiThau { get; set; } = null!;

    public int? LoaiMuaSam { get; set; }

    public int? HinhThucLuaChon { get; set; }

    public double? GiaGoiThau { get; set; }

    public string? NguonVon { get; set; }

    public int? TrangThai { get; set; }

    public DateTime? NgayMoiThau { get; set; }

    public DateTime? NgayDongThau { get; set; }

    public DateTime? NgayChonThau { get; set; }

    public DateTime? NgayKyHD { get; set; }

    public int? SoNhaThauNop { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<DUAN_QUANLYDUAN_HOPDONG> DUAN_QUANLYDUAN_HOPDONGs { get; set; } = new List<DUAN_QUANLYDUAN_HOPDONG>();

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
