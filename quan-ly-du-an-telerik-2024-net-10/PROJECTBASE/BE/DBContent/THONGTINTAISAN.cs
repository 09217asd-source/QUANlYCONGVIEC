using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class THONGTINTAISAN
{
    public Guid Id { get; set; }

    public string? MaTaiSan { get; set; }

    public string? TenTaiSan { get; set; }

    public int? SoLuong { get; set; }

    public Guid? PhongBanQuanLyId { get; set; }

    public Guid? NguoiQuanLyId { get; set; }

    public string? BarCode { get; set; }

    public DateTime? NgaySuDung { get; set; }

    public int? NamSanXuat { get; set; }

    public Guid? LoaiTaiSanId { get; set; }

    public Guid? DonViTinhId { get; set; }

    public double? NguyenGia { get; set; }

    public double? TyLeKhauHao { get; set; }

    public double? TyLeHaoMon { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? DonViQuanLyId { get; set; }

    public Guid? ChungLoaiTaiSanId { get; set; }

    public DateTime? NgayMua { get; set; }

    public bool IsCongCuDungCu { get; set; }

    public string? GhiChu { get; set; }

    public bool? IsXacNhan { get; set; }

    public DateTime? NgayDuocGiao { get; set; }

    public string? ThongSoKyThuat { get; set; }

    /// <summary>
    /// ID tham chiếu theo bảng SYS_TRANGTHAITAISAN
    /// </summary>
    public int TrangThaiId { get; set; }

    public virtual DM_DONVI? DonViQuanLy { get; set; }

    public virtual ICollection<KT_TSCD> KT_TSCDs { get; set; } = new List<KT_TSCD>();

    public virtual THONGTINNHANSU? NguoiQuanLy { get; set; }

    public virtual DM_PHONGBAN? PhongBanQuanLy { get; set; }

    public virtual ICollection<TAISAN_TAISANCANXULY> TAISAN_TAISANCANXULies { get; set; } = new List<TAISAN_TAISANCANXULY>();

    public virtual ICollection<THONGTINTAISAN_CHUYENGIAO> THONGTINTAISAN_CHUYENGIAOs { get; set; } = new List<THONGTINTAISAN_CHUYENGIAO>();

    public virtual ICollection<THONGTINTAISAN_LICHSUSUDUNG> THONGTINTAISAN_LICHSUSUDUNGs { get; set; } = new List<THONGTINTAISAN_LICHSUSUDUNG>();
}
