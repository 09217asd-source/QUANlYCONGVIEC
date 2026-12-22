using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DM_QUANLYDENGHITHANHTOAN
{
    public Guid Id { get; set; }

    public double? SoTienThanhToan { get; set; }

    public DateTime NgayTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool isActived { get; set; }

    public bool isDeleted { get; set; }

    public string? NguoiDeNghi { get; set; }

    public string? LyDo { get; set; }

    public bool IsDuyet { get; set; }

    public DateTime? NgayDeNghi { get; set; }

    public string? GhiChu { get; set; }

    public Guid? TongGiamDocId { get; set; }

    public Guid? TruongPhongId { get; set; }

    public string? BoPhan { get; set; }

    public Guid? NguoiDuyetId { get; set; }

    public string? ChungTu { get; set; }

    public Guid? KeToanId { get; set; }

    public int? TrangThaiChiId { get; set; }

    public Guid? NguoiXacNhanId { get; set; }

    public Guid? DuAnId { get; set; }

    public int Level { get; set; }

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }
}
