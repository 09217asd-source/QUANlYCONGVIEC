using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_NGHIEMTHU_KL
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? HopDongId { get; set; }

    public Guid? DotThanhToanId { get; set; }

    public string? SoBienBan { get; set; }

    public string? TenDot { get; set; }

    public DateTime? NgayNghiemThu { get; set; }

    public double? TongGiaTri { get; set; }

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

    public virtual ICollection<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET> DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIETs { get; set; } = new List<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>();

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;
}
