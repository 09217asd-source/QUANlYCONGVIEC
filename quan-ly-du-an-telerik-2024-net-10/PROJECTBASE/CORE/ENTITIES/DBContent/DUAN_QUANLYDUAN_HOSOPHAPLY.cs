using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_HOSOPHAPLY
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public int? LoaiHoSo { get; set; }

    public string TenHoSo { get; set; } = null!;

    public string? SoVanBan { get; set; }

    public DateTime? NgayBanHanh { get; set; }

    public string? CoQuanBanHanh { get; set; }

    public DateTime? NgayHieuLuc { get; set; }

    public DateTime? NgayHetHan { get; set; }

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
