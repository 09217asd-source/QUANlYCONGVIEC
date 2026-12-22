using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

// Phase 15 (30/11/2026): danh mục nhóm doanh thu — TK doanh thu theo chế độ + thuế GTGT gợi ý / không chịu thuế
public partial class KT_NHOMDOANHTHU
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string Ten { get; set; } = null!;

    public string TaiKhoanTT200 { get; set; } = null!;

    public string TaiKhoanTT133 { get; set; } = null!;

    public decimal? ThueSuatMacDinh { get; set; }

    public bool KhongChiuThue { get; set; }

    public string? MoTa { get; set; }

    public int ThuTu { get; set; }

    public bool IsActived { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public virtual ICollection<KT_HOADON> KT_HOADONs { get; set; } = new List<KT_HOADON>();
}
