using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class BANGLUONGCHINHLY
{
    public Guid Id { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? NoiLamViecId { get; set; }

    public DateTime? Thang { get; set; }

    public string? HoTen { get; set; }

    public string? TongGioCongThuong { get; set; }

    public string? TongGioCongOT { get; set; }

    public string? TongGioCong { get; set; }

    public string? DonGiaTrungBinh { get; set; }

    public double? ThanhTien { get; set; }

    public string? GhiChu { get; set; }
}
