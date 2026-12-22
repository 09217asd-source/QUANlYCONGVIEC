using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_KEHOACH_CHIPHI_CHITIET
{
    public Guid Id { get; set; }

    public Guid KeHoachId { get; set; }

    public Guid NhomViecId { get; set; }

    public string NoiDungChi { get; set; } = null!;

    /// <summary>
    /// 1. Theo nhân sự: Số nhân sự * đơn giá mỗi người, 2. Theo khối lượng: Khối lượng * Đơn giá mỗi đơn vị, 3. Khoản cố định: Nhập trực tiếp
    /// </summary>
    public int CachTinhId { get; set; }

    public int? SoNhanSu { get; set; }

    public double? KhoiLuong { get; set; }

    public double? DonGia { get; set; }

    public double ThanhTien { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public string? DVT { get; set; }

    public double? SoLuong { get; set; }

    public double? ThoiGian { get; set; }

    /// <summary>Đơn vị của Thời gian (tháng / ngày …) — cột thêm 14/12, NULL = không ghi</summary>
    public string? DonViThoiGian { get; set; }

    public bool IsDauRa { get; set; }

    public int HeSoQuyDoi { get; set; }
}
