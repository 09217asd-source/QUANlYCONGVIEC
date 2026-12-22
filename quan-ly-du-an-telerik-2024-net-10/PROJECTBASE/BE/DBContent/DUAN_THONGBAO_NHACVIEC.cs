using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DUAN_THONGBAO_NHACVIEC
{
    public Guid Id { get; set; }

    public Guid CongViecId { get; set; }

    public Guid UserId { get; set; }

    public string LoaiNhac { get; set; } = null!;

    public string TieuDe { get; set; } = null!;

    public string? NoiDung { get; set; }

    public string? Url { get; set; }

    public string? MucDo { get; set; }

    public bool DaDoc { get; set; }

    public bool DaAn { get; set; }

    public DateTime NgayNhac { get; set; }

    public DateTime? NgayDoc { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }

    public virtual TAIKHOAN User { get; set; } = null!;
}
