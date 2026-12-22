using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_KEHOACH_CHIPHI_LICHSU
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public DateTime NgayKeHoach { get; set; }

    public double TongChiPhiKeHoach { get; set; }

    public int SoNhomViec { get; set; }

    /// <summary>
    /// 0: Chưa gửi, 1: Chờ duyệt, 2: Đã duyệt, 3: Từ chối
    /// </summary>
    public int TrangThai { get; set; }

    public string? NguoiDuyet { get; set; }

    public DateTime? NgayDuyet { get; set; }

    public string? LyDoDieuChinh { get; set; }

    public int PhienBan { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
