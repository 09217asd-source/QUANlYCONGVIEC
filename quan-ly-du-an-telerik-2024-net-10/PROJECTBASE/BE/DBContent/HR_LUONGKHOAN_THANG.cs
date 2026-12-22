using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_LUONGKHOAN_THANG
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public decimal? MucTienCongKhoan { get; set; }

    public decimal? SoNgayCong { get; set; }

    public decimal? ThanhTien { get; set; }

    public decimal? NgayNghiTangThem { get; set; }

    public decimal? TongThucLanh { get; set; }

    public string? GhiChu { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsActived { get; set; }

    public DateTime? NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDaTinhLuong { get; set; }

    public bool IsKhoaDuLieu { get; set; }

    public bool IsDieuChinhTay { get; set; }

    public DateTime? NgayTinhLuong { get; set; }

    public string? NguoiTinhLuong { get; set; }

    public decimal? SoNgayLamViec { get; set; }

    public decimal? SoNgayLamViecQuyDinh { get; set; }

    public bool? IsChamCong { get; set; }

    public int? LoaiNhanVienId { get; set; }

    public bool IsXacNhanTinhLuong { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
