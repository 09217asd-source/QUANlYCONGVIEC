using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_GIAINGAN
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? KeHoachVonId { get; set; }

    public Guid? HopDongId { get; set; }

    public Guid? DotThanhToanId { get; set; }

    public DateTime? NgayGiaiNgan { get; set; }

    public double? SoTien { get; set; }

    public string? NguonVon { get; set; }

    public string? ChungTu { get; set; }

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

    public virtual DUAN_QUANLYDUAN_KEHOACHVON? KeHoachVon { get; set; }
}
