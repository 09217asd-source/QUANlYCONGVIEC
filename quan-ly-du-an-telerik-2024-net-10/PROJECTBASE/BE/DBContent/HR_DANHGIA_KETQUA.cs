using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_DANHGIA_KETQUA
{
    public Guid Id { get; set; }

    public Guid KyId { get; set; }

    public Guid TaiKhoanId { get; set; }

    public Guid? NhanSuId { get; set; }

    public string? HoTen { get; set; }

    public string NhomTinh { get; set; } = null!;

    public int? SoViec { get; set; }

    public double? Hdm { get; set; }

    public double? Htt { get; set; }

    public double? GioTest { get; set; }

    public double? GioOT { get; set; }

    public double? NgayCongThuc { get; set; }

    public decimal? KDoi { get; set; }

    public decimal? KDuyet { get; set; }

    public double? Hhq { get; set; }

    public double? HChuan { get; set; }

    public decimal? HS { get; set; }

    public decimal? KClThang { get; set; }

    public double? DiemVuot { get; set; }

    public string? XepLoai { get; set; }

    public string? SnapshotJson { get; set; }

    public DateTime NgayTinh { get; set; }

    public string? NguoiTinh { get; set; }

    public int? SoViecDuyet { get; set; }

    public double? HhqTrucTiep { get; set; }

    public int? SoNVDuyet { get; set; }

    public double? BQNhanVien { get; set; }

    public decimal? TyLeCoMat { get; set; }

    public int? SoCapDuoi { get; set; }

    public int? SoLoiSauHT { get; set; }

    public decimal? TruLoiSauHT { get; set; }

    public int? SoViecSaiTQ { get; set; }

    public virtual THONGTINNHANSU? NhanSu { get; set; }

    public virtual TAIKHOAN TaiKhoan { get; set; } = null!;
}
