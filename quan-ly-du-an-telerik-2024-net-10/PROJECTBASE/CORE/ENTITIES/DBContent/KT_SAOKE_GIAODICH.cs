using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KT_SAOKE_GIAODICH
{
    public Guid Id { get; set; }

    public string KhoaTrung { get; set; } = null!;

    public DateOnly NgayGiaoDich { get; set; }

    public decimal SoTien { get; set; }

    public string? NoiDung { get; set; }

    public string? SoGiaoDich { get; set; }

    public Guid? TaiKhoanChuyenId { get; set; }

    public string TrangThai { get; set; } = null!;

    public Guid? PhieuThuId { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? HoaDonId { get; set; }

    public Guid? HopDongId { get; set; }

    public Guid? DotThanhToanId { get; set; }

    public string? GhiChu { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }

    public virtual DUAN_QUANLYDUAN_DOTTHANHTOAN? DotThanhToan { get; set; }

    public virtual KT_HOADON? HoaDon { get; set; }

    public virtual DUAN_QUANLYDUAN_HOPDONG? HopDong { get; set; }

    public virtual TAICHINH_QUANLYTHU? PhieuThu { get; set; }

    public virtual DM_TAIKHOANCHUYEN? TaiKhoanChuyen { get; set; }
}
