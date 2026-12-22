using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class QUANLYDENGHITHANHTOAN_DINHKEM
{
    public Guid Id { get; set; }

    public int? Loai { get; set; }

    public Guid QuanLyDeNghiThanhToanId { get; set; }

    public string TenTapTin { get; set; } = null!;

    public string? MoRong { get; set; }

    public double? KichThuoc { get; set; }

    public string URL { get; set; } = null!;
}
