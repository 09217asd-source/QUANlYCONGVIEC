using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_NHATKY
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? DuToanHangMucId { get; set; }

    public DateTime? Ngay { get; set; }

    public string? ThoiTiet { get; set; }

    public int? SoNhanLuc { get; set; }

    public string? ThietBi { get; set; }

    public string? NoiDungThucHien { get; set; }

    public double? KhoiLuongThucHien { get; set; }

    public string? VanDe { get; set; }

    public string? NguoiGhi { get; set; }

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

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
