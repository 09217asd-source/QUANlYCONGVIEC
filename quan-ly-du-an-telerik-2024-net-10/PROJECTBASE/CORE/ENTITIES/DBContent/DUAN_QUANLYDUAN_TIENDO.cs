using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_TIENDO
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? GoiThauId { get; set; }

    public Guid? ParentId { get; set; }

    public Guid? DuToanHangMucId { get; set; }

    public string? STT { get; set; }

    public string? MaWBS { get; set; }

    public string TenCongViec { get; set; } = null!;

    public bool IsNhom { get; set; }

    public bool IsMoc { get; set; }

    public DateTime? KeHoach_TuNgay { get; set; }

    public DateTime? KeHoach_DenNgay { get; set; }

    public DateTime? ThucTe_TuNgay { get; set; }

    public DateTime? ThucTe_DenNgay { get; set; }

    public DateTime? Baseline_TuNgay { get; set; }

    public DateTime? Baseline_DenNgay { get; set; }

    public double? SoNgay { get; set; }

    public double? PhanTramHoanThanh { get; set; }

    public double? TrongSo { get; set; }

    public Guid? NguoiThucHienId { get; set; }

    public int? TrangThai { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC> DUAN_QUANLYDUAN_TIENDO_PHUTHUOCTienDoTruocs { get; set; } = new List<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>();

    public virtual ICollection<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC> DUAN_QUANLYDUAN_TIENDO_PHUTHUOCTienDos { get; set; } = new List<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>();

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
