using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class KT_HOADON
{
    public Guid Id { get; set; }

    public string Loai { get; set; } = null!;

    public string? MauSo { get; set; }

    public string? KyHieu { get; set; }

    public string? SoHoaDon { get; set; }

    public DateOnly? NgayLap { get; set; }

    public DateOnly? NgayKy { get; set; }

    public string? DoiTac { get; set; }

    public string? MST { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? ChuDauTuId { get; set; }

    public Guid? NhaCungCapId { get; set; }

    public string? NoiDung { get; set; }

    public decimal TienTruocThue { get; set; }

    public decimal ThueSuat { get; set; }

    public decimal TienThue { get; set; }

    public decimal TongThanhToan { get; set; }

    public string TrangThai { get; set; } = null!;

    public string? MaCQT { get; set; }

    public Guid? ChungTuGocId { get; set; }

    public string? ChungTuGocType { get; set; }

    public Guid? ButToanId { get; set; }

    public string? CheDo { get; set; }

    public bool IsDeleted { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }

    public virtual KT_BUTTOAN? ButToan { get; set; }

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }
}
