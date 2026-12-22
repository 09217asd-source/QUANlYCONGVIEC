using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CAUHINH_THANGCONG
{
    public Guid Id { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public DateOnly TuNgay { get; set; }

    public DateOnly DenNgay { get; set; }

    public Guid? ChinhSachNgayCongId { get; set; }

    public string? MaChinhSach { get; set; }

    public string? TenChinhSach { get; set; }

    public int TongNgayTrongThang { get; set; }

    public int SoNgayThuBay { get; set; }

    public int SoNgayChuNhat { get; set; }

    public decimal SoCongTheoLich { get; set; }

    public decimal SoNgayNghiLe { get; set; }

    public decimal SoNgayNghiBu { get; set; }

    public decimal SoNgayLamBu { get; set; }

    public decimal SoNgayCongChuan { get; set; }

    public string? GhiChu { get; set; }

    public bool IsKhoa { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }
}
