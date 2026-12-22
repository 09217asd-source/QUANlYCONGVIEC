using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class vw_KHACHHANG
{
    public Guid Id { get; set; }

    public string MaToChuc { get; set; } = null!;

    public string TenToChuc { get; set; } = null!;

    public string? TenDayDu { get; set; }

    public string? MaSoThue { get; set; }

    public string? DiaChi { get; set; }

    public string? Email { get; set; }

    public string? NguoiLienHe { get; set; }

    public string? SoLienHe { get; set; }

    public Guid? TinhThanhId { get; set; }

    public bool IsActived { get; set; }

    public int? SoDuAn { get; set; }

    public int? SoCoHoi { get; set; }

    public int? SoBaoGia { get; set; }

    public int? SoHopDong { get; set; }

    public decimal DoanhThuHoaDon { get; set; }

    public decimal CongNo131 { get; set; }
}
