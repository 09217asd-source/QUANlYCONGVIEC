using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAICHINH_QUANLYCHI_LICHSU
{
    public Guid Id { get; set; }

    public DateTime NgayTao { get; set; }

    public bool? IsTrangThai { get; set; }

    public Guid? NguoiNhanId { get; set; }

    public Guid? QuanLyChiId { get; set; }

    public string Action { get; set; } = null!;

    public Guid? NguoiThaoTacId { get; set; }

    public string? LyDoTraVe { get; set; }
}
