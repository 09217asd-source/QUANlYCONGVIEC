using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DUAN_CHIPHI_TUCHI
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid NguoiChiId { get; set; }

    public DateTime NgayChi { get; set; }

    public double SoTien { get; set; }

    public string NoiDungChi { get; set; } = null!;

    public int? HinhThucThanhToan { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
