using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_CAUHINH_LUONG
{
    public Guid Id { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public decimal? LuongCoSo { get; set; }

    public decimal? LuongToiThieuVung { get; set; }

    public decimal? SoNgayCongChuan { get; set; }

    public decimal? TyLeBhxhNld { get; set; }

    public decimal? TyLeBhytNld { get; set; }

    public decimal? TyLeBhtnNld { get; set; }

    public decimal? TyLeBhxhDv { get; set; }

    public decimal? TyLeBhytDv { get; set; }

    public decimal? TyLeBhtnDv { get; set; }

    public decimal? TyLeKpcdDv { get; set; }

    public decimal? HeSoOtNgayThuong { get; set; }

    public decimal? HeSoOtNgayNghi { get; set; }

    public decimal? HeSoOtNgayLe { get; set; }

    public decimal? GiamTruBanThan { get; set; }

    public decimal? GiamTruNguoiPhuThuoc { get; set; }

    public decimal? TyLeThuViec { get; set; }

    public decimal? ChuyenCanMacDinh { get; set; }

    public bool IsKhoa { get; set; }

    public string? GhiChu { get; set; }

    public DateTime? NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsActived { get; set; }

    public bool? ChiXangXe { get; set; }
}
