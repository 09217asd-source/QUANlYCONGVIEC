using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_DM_PHUCAP_DINHMUC
{
    public Guid Id { get; set; }

    public Guid PhuCapId { get; set; }

    public int KieuTinh { get; set; }

    public int? TuThang { get; set; }

    public int? DenThang { get; set; }

    public Guid? ChucVuId { get; set; }

    public int DonViTinh { get; set; }

    public decimal SoTien { get; set; }

    public decimal? TyLe { get; set; }

    public bool IsTinhTheoNgayCong { get; set; }

    public bool IsMacDinh { get; set; }

    public string? GhiChu { get; set; }

    public int? ThuTu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public string? TenGoi { get; set; }

    public DateOnly? NgayApDung { get; set; }

    public virtual DM_CHUCVU? ChucVu { get; set; }

    public virtual HR_DM_PHUCAP PhuCap { get; set; } = null!;
}
