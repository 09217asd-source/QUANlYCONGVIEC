using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string? DoiTuong { get; set; }

    public DateTime? ThoiGianBatDau { get; set; }

    public DateTime? ThoiGianKetThuc { get; set; }

    public string? Tai { get; set; }

    public string? DiaChi { get; set; }

    public string? TaiLieuLamCanCuNghiemThu { get; set; }

    public string? NghiemThuVeChatLuong { get; set; }

    public string? NghiemThuVeKhoiLuongThucHien { get; set; }

    public string? NghiemThuVeTienDoThucHien { get; set; }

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
