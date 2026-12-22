using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_CHUDAUTU
{
    public Guid Id { get; set; }

    public string MaToChuc { get; set; } = null!;

    public string TenToChuc { get; set; } = null!;

    public string? MaSoThue { get; set; }

    public string? DiaChi { get; set; }

    public string? Email { get; set; }

    public string? SoTaiKhoan { get; set; }

    public Guid? NganHangId { get; set; }

    public string? NguoiLienHe { get; set; }

    public string? SoLienHe { get; set; }

    public Guid? TinhThanhId { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? DonViId { get; set; }

    public string? TenDayDu { get; set; }

    public virtual ICollection<DUAN_QUANLYDUAN> DUAN_QUANLYDUANs { get; set; } = new List<DUAN_QUANLYDUAN>();

    public virtual ICollection<KH_BAOGIum> KH_BAOGIa { get; set; } = new List<KH_BAOGIum>();

    public virtual ICollection<KH_CHAMSOC> KH_CHAMSOCs { get; set; } = new List<KH_CHAMSOC>();

    public virtual ICollection<KH_COHOI> KH_COHOIs { get; set; } = new List<KH_COHOI>();

    public virtual KH_NGUOILIENHE? KH_NGUOILIENHE { get; set; }

    public virtual ICollection<KT_HOADON> KT_HOADONs { get; set; } = new List<KT_HOADON>();
}
