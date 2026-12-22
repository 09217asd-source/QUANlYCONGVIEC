using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_BIENBANNGHIEMTHU
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public DateTime? ThoiGianKiemThu_BatDau { get; set; }

    public DateTime? ThoiGianKiemThu_KetThuc { get; set; }

    public DateTime? ThoiGianNghiemThu_BatDau { get; set; }

    public DateTime? ThoiGianNghiemThu_KetThuc { get; set; }

    public string? ThoiGianNghiemThu_Tai { get; set; }

    public string? ThoiGianNghiemThu_DiaChi { get; set; }

    public string? TaiLieuLamCanCuNghiemThu { get; set; }

    public string? ChatLuongNghiemThu { get; set; }

    public string? ChucNangDuaVaoVanHanh { get; set; }

    public string? NghiemThuVeTienDo { get; set; }

    public string? NoiDungVanHanh { get; set; }

    public string? KetLuan { get; set; }

    public string? PhuLuc { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
