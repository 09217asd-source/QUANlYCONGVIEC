using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAIKHOAN_LOAICONGVIEC
{
    public Guid Id { get; set; }

    public Guid LoaiCongViecId { get; set; }

    public Guid TaiKhoanId { get; set; }
}
