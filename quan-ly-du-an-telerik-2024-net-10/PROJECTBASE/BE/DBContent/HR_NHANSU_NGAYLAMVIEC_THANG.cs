using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_NHANSU_NGAYLAMVIEC_THANG
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public decimal SoNgayLamViecQuyDinh { get; set; }

    public decimal SoNgayLamViecNhanSu { get; set; }

    public decimal? SoNgayDieuChinh { get; set; }

    public decimal SoNgayTinhLuong { get; set; }

    public decimal SoGioTieuChuan { get; set; }

    public string? LyDoDieuChinh { get; set; }

    public string? GhiChu { get; set; }

    public int TrangThaiChot { get; set; }

    public bool IsKhoa { get; set; }

    public DateTime? NgayChotCong { get; set; }

    public string? NguoiChotCong { get; set; }

    public DateTime? NgayChotLuong { get; set; }

    public string? NguoiChotLuong { get; set; }

    public DateTime? NgayMoKhoa { get; set; }

    public string? NguoiMoKhoa { get; set; }

    public string? LyDoMoKhoa { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
