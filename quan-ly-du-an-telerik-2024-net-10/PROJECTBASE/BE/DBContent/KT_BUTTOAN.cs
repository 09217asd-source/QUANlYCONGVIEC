using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class KT_BUTTOAN
{
    public Guid Id { get; set; }

    public string? SoChungTu { get; set; }

    public DateOnly? NgayChungTu { get; set; }

    public DateOnly? NgayHachToan { get; set; }

    public string? DienGiai { get; set; }

    public string? CheDo { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? ChungTuGocId { get; set; }

    public string? ChungTuGocType { get; set; }

    public decimal TongTien { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }

    public virtual ICollection<KT_BUTTOAN_CHITIET> KT_BUTTOAN_CHITIETs { get; set; } = new List<KT_BUTTOAN_CHITIET>();

    public virtual ICollection<KT_HOADON> KT_HOADONs { get; set; } = new List<KT_HOADON>();
}
