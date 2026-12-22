using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HT_VITRI_MACDINH
{
    public Guid Id { get; set; }

    public string Loai { get; set; } = null!;

    public Guid? DonViId { get; set; }

    public Guid? TaiKhoanId { get; set; }

    public string? Ten { get; set; }

    public string? DiaChi { get; set; }

    public decimal LAT { get; set; }

    public decimal LON { get; set; }

    public int BanKinhM { get; set; }

    public DateTime NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public Guid? RefId { get; set; }
}
