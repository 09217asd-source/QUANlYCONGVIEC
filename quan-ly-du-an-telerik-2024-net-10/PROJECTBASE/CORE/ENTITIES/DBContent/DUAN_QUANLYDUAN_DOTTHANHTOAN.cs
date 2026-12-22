using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_DOTTHANHTOAN
{
    public Guid Id { get; set; }

    public Guid HopDongId { get; set; }

    public Guid DuAnId { get; set; }

    public int? SoDot { get; set; }

    public string? TenDot { get; set; }

    public string? MocDieuKien { get; set; }

    public double? TyLePhanTram { get; set; }

    public double? SoTien { get; set; }

    public DateTime? NgayDuKien { get; set; }

    public DateTime? NgayThucTe { get; set; }

    public bool DaThanhToan { get; set; }

    public Guid? DeNghiThanhToanId { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public string? MaTienTe { get; set; }

    public double? TyGia { get; set; }

    public DateOnly? NgayNghiemThu { get; set; }

    public DateOnly? NgayXuatHoaDon { get; set; }

    public string? SoHoaDon { get; set; }

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;

    public virtual DUAN_QUANLYDUAN_HOPDONG HopDong { get; set; } = null!;

    public virtual ICollection<KT_HOPDONG_THUTRUOC> KT_HOPDONG_THUTRUOCs { get; set; } = new List<KT_HOPDONG_THUTRUOC>();

    public virtual ICollection<KT_SAOKE_GIAODICH> KT_SAOKE_GIAODICHes { get; set; } = new List<KT_SAOKE_GIAODICH>();
}
