using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_DANHGIA_PHUCKHAO
{
    public Guid Id { get; set; }

    public Guid CongViecId { get; set; }

    public Guid TaiKhoanId { get; set; }

    public Guid? NguoiXuLyId { get; set; }

    public string NoiDung { get; set; } = null!;

    public double? HhqLucGui { get; set; }

    public byte TrangThai { get; set; }

    public string? KetLuan { get; set; }

    public double? HhqSauXuLy { get; set; }

    public Guid? NguoiXuLyThucTe { get; set; }

    public DateTime? NgayXuLy { get; set; }

    public DateTime NgayTao { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYCONGVIEC CongViec { get; set; } = null!;

    public virtual TAIKHOAN TaiKhoan { get; set; } = null!;
}
