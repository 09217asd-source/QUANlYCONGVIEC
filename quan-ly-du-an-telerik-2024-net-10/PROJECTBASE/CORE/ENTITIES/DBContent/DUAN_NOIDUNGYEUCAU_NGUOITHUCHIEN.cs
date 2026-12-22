using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN
{
    public Guid Id { get; set; }

    public Guid YeuCauId { get; set; }

    public Guid NguoiThucHienId { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }
}
