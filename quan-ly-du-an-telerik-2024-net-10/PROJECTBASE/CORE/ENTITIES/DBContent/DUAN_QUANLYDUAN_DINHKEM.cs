using System;

namespace ENTITIES.DBContent;

// QLDA Phase 7 - Đính kèm dùng chung (polymorphic) cho mọi phân hệ QLDA mới, khóa theo RefId + RefType.
// Khớp DOCUMENTS/DuAn/phase7_dinhkem_dungchung.sql
public partial class DUAN_QUANLYDUAN_DINHKEM
{
    public Guid Id { get; set; }

    public Guid RefId { get; set; }             // Id bản ghi cha

    public string RefType { get; set; } = null!; // tên phân hệ (DUTOAN, TIENDO, HOSOPHAPLY...)

    public string TenFile { get; set; } = null!;

    public string? TenMoRong { get; set; }

    public double? DoLon { get; set; }

    public string Url { get; set; } = null!;

    public string? TenTapTinFull { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public bool IsDeleted { get; set; }
}
