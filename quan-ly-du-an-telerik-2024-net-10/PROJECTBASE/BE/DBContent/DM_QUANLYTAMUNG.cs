using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DM_QUANLYTAMUNG
{
    public Guid Id { get; set; }

    public double? SoTienTamUng { get; set; }

    public string? SoTienTamUng_Chu { get; set; }

    public DateTime NgayTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool isActived { get; set; }

    public bool isDeleted { get; set; }

    public string? NguoiYeuCau { get; set; }

    public string? LyDo { get; set; }

    public bool IsDuyet { get; set; }

    public string? SoTamUng { get; set; }

    public DateTime? NgayTamUng { get; set; }

    public string? GhiChu { get; set; }

    public Guid? TongGiamDocId { get; set; }

    public Guid? TruongPhongId { get; set; }

    public string? BoPhan { get; set; }

    public Guid? NguoiDuyetId { get; set; }

    public Guid? KeToanId { get; set; }

    public int? TrangThaiChiId { get; set; }

    public Guid? NguoiXacNhanId { get; set; }

    public Guid DuAnId { get; set; }

    public int Level { get; set; }

    public bool? IsTamUngLuong { get; set; }

    public virtual ICollection<DM_QUANLYTHANHTOANTAMUNG> DM_QUANLYTHANHTOANTAMUNGs { get; set; } = new List<DM_QUANLYTHANHTOANTAMUNG>();

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
