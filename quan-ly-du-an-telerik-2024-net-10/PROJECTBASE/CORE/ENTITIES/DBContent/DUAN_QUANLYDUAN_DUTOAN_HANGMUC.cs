using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_DUTOAN_HANGMUC
{
    public Guid Id { get; set; }

    public Guid DuToanId { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? ParentId { get; set; }

    public string? STT { get; set; }

    public string? MaHieu { get; set; }

    public string NoiDungCongViec { get; set; } = null!;

    public string? DVT { get; set; }

    public double? KhoiLuong { get; set; }

    public double? DonGiaVatLieu { get; set; }

    public double? DonGiaNhanCong { get; set; }

    public double? DonGiaMay { get; set; }

    public double? DonGia { get; set; }

    public double? ThanhTien { get; set; }

    public bool IsNhom { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;

    public virtual DUAN_QUANLYDUAN_DUTOAN DuToan { get; set; } = null!;
}
