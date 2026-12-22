using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYCONGVIEC_LOAICONGVIEC
{
    public Guid Id { get; set; }

    public Guid LoaiCongViecId { get; set; }

    public Guid CongViecId { get; set; }
}
