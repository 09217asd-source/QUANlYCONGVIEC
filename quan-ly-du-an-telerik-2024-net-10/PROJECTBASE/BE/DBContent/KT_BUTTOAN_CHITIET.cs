using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class KT_BUTTOAN_CHITIET
{
    public Guid Id { get; set; }

    public Guid ButToanId { get; set; }

    public int Dong { get; set; }

    public string? TaiKhoanNo { get; set; }

    public string? TaiKhoanCo { get; set; }

    public decimal SoTien { get; set; }

    public Guid? DoiTuongId { get; set; }

    public string? DoiTuongType { get; set; }

    public Guid? DuAnId { get; set; }

    public string? DienGiai { get; set; }

    public virtual KT_BUTTOAN ButToan { get; set; } = null!;

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }
}
