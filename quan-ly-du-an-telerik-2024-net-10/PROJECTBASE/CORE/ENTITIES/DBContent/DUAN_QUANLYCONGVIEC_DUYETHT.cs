using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYCONGVIEC_DUYETHT
{
    public Guid CongViecId { get; set; }

    public Guid? NguoiDuyetId { get; set; }

    public DateTime? NgayGan { get; set; }

    public string? NguoiGan { get; set; }

    public DateTime? NgayDuyet { get; set; }

    public Guid? NguoiDuyetThucTeId { get; set; }

    public decimal? SoGioDuyet { get; set; }

    public string? NoiDungDuyet { get; set; }

    public Guid? CongViecDuyetId { get; set; }

    public Guid? ChiTietDuyetId { get; set; }

    public virtual DUAN_QUANLYCONGVIEC CongViec { get; set; } = null!;
}
