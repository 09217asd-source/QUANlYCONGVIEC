using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_CONGVIEC
{
    public Guid Id { get; set; }

    public string? Ma { get; set; }

    public string? TenGoi { get; set; }

    public string? DinhMuc { get; set; }

    public int? DonVi { get; set; }

    public double? MucCongMin { get; set; }

    public double? MucCongMinCN { get; set; }

    public string? YeuCauSp { get; set; }

    public double? DinhMucSaiSot { get; set; }

    public double? Theo01h { get; set; }

    /// <summary>
    /// 1: Theo ngày 2: sản lượng
    /// </summary>
    public int? LoaiChamCongId { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
