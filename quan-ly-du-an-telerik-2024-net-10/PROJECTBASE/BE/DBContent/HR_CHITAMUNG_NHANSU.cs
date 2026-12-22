using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_CHITAMUNG_NHANSU
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public DateOnly? NgayChi { get; set; }

    public string? SoTaiKhoan { get; set; }

    public string? TenDonViThuHuong { get; set; }

    public string? NganHangThuHuong { get; set; }

    public decimal SoTien { get; set; }

    public string? ChiTietThanhToan { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
