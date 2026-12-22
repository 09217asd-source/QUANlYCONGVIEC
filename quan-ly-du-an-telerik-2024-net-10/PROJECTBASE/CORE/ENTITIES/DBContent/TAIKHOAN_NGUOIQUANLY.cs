using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAIKHOAN_NGUOIQUANLY
{
    public Guid Id { get; set; }

    public Guid TaiKhoanId { get; set; }

    public Guid NguoiQuanLyId { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
