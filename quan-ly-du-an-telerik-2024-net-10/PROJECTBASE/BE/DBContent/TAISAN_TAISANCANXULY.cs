using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class TAISAN_TAISANCANXULY
{
    public Guid Id { get; set; }

    public Guid TaiSanId { get; set; }

    public Guid LoaiXuLyId { get; set; }

    public string? LyDo { get; set; }

    public string? DeXuat { get; set; }

    /// <summary>
    /// 1 - Chờ xử lý, 2 - Đang xử lý, 3 - Đã xử lý
    /// </summary>
    public int TinhTrangId { get; set; }

    public DateTime? NgayXuLy { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual THONGTINTAISAN TaiSan { get; set; } = null!;
}
