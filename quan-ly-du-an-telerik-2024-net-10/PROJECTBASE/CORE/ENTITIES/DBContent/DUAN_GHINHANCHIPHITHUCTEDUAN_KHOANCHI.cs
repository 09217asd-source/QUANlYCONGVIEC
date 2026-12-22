using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI
{
    public Guid Id { get; set; }

    public Guid? KeHoachId { get; set; }

    public Guid? DongKeHoachId { get; set; }

    /// <summary>
    /// Nếu Guid.Empty: Phát sinh khác
    /// </summary>
    public Guid? NhomViecId { get; set; }

    public string? TenNhomViec { get; set; }

    public string? NoiDungChi { get; set; }

    public DateTime? NgayChi { get; set; }

    public int? SoNhanSu { get; set; }

    public double? KhoiLuongDat { get; set; }

    public double? DonGiaChi { get; set; }

    public double? ThanhTienThucTe { get; set; }

    /// <summary>
    /// 1: Theo dự án 2: Phát sinh
    /// </summary>
    public int? NguonId { get; set; }

    public string? TenNguon { get; set; }

    public string? GhiChu { get; set; }

    /// <summary>
    /// 0: Chờ duyệt, 1. Đã chi
    /// </summary>
    public int TrangThaiId { get; set; }

    public double? SoLuong { get; set; }

    public string? DVT { get; set; }

    public double? ThoiGian { get; set; }
}
