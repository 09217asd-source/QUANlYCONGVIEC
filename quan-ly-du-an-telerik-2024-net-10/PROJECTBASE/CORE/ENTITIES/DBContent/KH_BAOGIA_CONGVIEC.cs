using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KH_BAOGIA_CONGVIEC
{
    public Guid Id { get; set; }

    public Guid BaoGiaId { get; set; }

    public Guid CongViecId { get; set; }

    public byte[] KhoaNoiDung { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public virtual KH_BAOGIum BaoGia { get; set; } = null!;

    public virtual DUAN_QUANLYCONGVIEC CongViec { get; set; } = null!;
}
