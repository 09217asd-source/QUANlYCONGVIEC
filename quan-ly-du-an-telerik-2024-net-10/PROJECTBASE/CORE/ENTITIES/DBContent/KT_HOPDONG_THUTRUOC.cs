using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KT_HOPDONG_THUTRUOC
{
    public Guid Id { get; set; }

    public Guid HopDongId { get; set; }

    public string Loai { get; set; } = null!;

    public Guid? PhieuThuId { get; set; }

    public Guid? DotThanhToanId { get; set; }

    public decimal SoTien { get; set; }

    public DateOnly Ngay { get; set; }

    public string? GhiChu { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }

    public bool IsDeleted { get; set; }

    public string? NguoiXoa { get; set; }

    public DateTime? NgayXoa { get; set; }

    public virtual DUAN_QUANLYDUAN_DOTTHANHTOAN? DotThanhToan { get; set; }

    public virtual DUAN_QUANLYDUAN_HOPDONG HopDong { get; set; } = null!;

    public virtual TAICHINH_QUANLYTHU? PhieuThu { get; set; }
}
