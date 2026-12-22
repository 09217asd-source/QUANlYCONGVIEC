using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_CAYDUAN_CHIPHI
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid LoaiChiPhiId { get; set; }

    public double DonGiaThucTe { get; set; }

    public double SoLuong { get; set; }

    public double ThanhTien { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsActived { get; set; }
}
