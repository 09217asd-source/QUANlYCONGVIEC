using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class KT_TSCD
{
    public Guid Id { get; set; }

    public string? Ma { get; set; }

    public string Ten { get; set; } = null!;

    public string Loai { get; set; } = null!;

    public string? NhomTS { get; set; }

    public decimal NguyenGia { get; set; }

    public DateOnly? NgaySuDung { get; set; }

    public int SoKyKhauHao { get; set; }

    public string PhuongPhap { get; set; } = null!;

    public decimal GiaTriDaKH { get; set; }

    public string? TaiKhoanTS { get; set; }

    public string? TaiKhoanKH { get; set; }

    public string? TaiKhoanChiPhi { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? TaiSanGocId { get; set; }

    public string? Nguon { get; set; }

    public string? BoPhan { get; set; }

    public string TrangThai { get; set; } = null!;

    public string? CheDo { get; set; }

    public bool IsDeleted { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }

    public virtual THONGTINTAISAN? TaiSanGoc { get; set; }
}
