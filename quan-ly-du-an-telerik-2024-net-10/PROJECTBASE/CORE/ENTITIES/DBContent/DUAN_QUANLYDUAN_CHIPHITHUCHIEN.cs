using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_CHIPHITHUCHIEN
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    /// <summary>
    /// 1: Chi phí hồ sơ;
    /// 2: Chi phí triển khai;
    /// 3: Chi phí code;
    /// </summary>
    public int ThanhPhanId { get; set; }

    public Guid? GiaiDoanId { get; set; }

    public Guid? CongViecTrongGiaiDoanId { get; set; }

    public string? NoiDung { get; set; }

    public double? SoLuong { get; set; }

    public double? DonGia { get; set; }

    public double? ThanhTien { get; set; }
}
