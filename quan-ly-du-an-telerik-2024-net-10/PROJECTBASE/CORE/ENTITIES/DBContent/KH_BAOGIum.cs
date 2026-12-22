using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KH_BAOGIum
{
    public Guid Id { get; set; }

    public string SoBaoGia { get; set; } = null!;

    public Guid? CoHoiId { get; set; }

    public Guid ChuDauTuId { get; set; }

    public string TieuDe { get; set; } = null!;

    public DateOnly NgayBaoGia { get; set; }

    public DateOnly? HieuLucDen { get; set; }

    public byte? LoaiTinhPhi { get; set; }

    public decimal ThueSuat { get; set; }

    public decimal TongTruocThue { get; set; }

    public decimal TienThue { get; set; }

    public decimal TongCong { get; set; }

    public string? DieuKhoan { get; set; }

    public byte TrangThai { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? HopDongId { get; set; }

    public DateTime? NgayChapNhan { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDeleted { get; set; }

    public string? MauIn { get; set; }

    public Guid? DonViId { get; set; }

    public string? TuyChonIn { get; set; }

    public bool DuAnTuTao { get; set; }

    public virtual DM_CHUDAUTU ChuDauTu { get; set; } = null!;

    public virtual KH_COHOI? CoHoi { get; set; }

    public virtual DM_DONVI? DonVi { get; set; }

    public virtual ICollection<KH_BAOGIA_CONGVIEC> KH_BAOGIA_CONGVIECs { get; set; } = new List<KH_BAOGIA_CONGVIEC>();

    public virtual ICollection<KH_BAOGIA_DONG> KH_BAOGIA_DONGs { get; set; } = new List<KH_BAOGIA_DONG>();

    public virtual ICollection<KH_BAOGIA_DOT> KH_BAOGIA_DOTs { get; set; } = new List<KH_BAOGIA_DOT>();
}
