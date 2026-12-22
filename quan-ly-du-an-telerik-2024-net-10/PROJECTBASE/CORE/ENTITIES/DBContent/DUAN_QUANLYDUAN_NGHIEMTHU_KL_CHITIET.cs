using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET
{
    public Guid Id { get; set; }

    public Guid NghiemThuId { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? DuToanHangMucId { get; set; }

    public string? NoiDungCongViec { get; set; }

    public string? DVT { get; set; }

    public double? KhoiLuongHopDong { get; set; }

    public double? KhoiLuongLuyKeTruoc { get; set; }

    public double? KhoiLuongKyNay { get; set; }

    public double? DonGia { get; set; }

    public double? ThanhTienKyNay { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN_NGHIEMTHU_KL NghiemThu { get; set; } = null!;
}
