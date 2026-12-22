using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAICHINH_QUANLYTHU_LICHSU
{
    public Guid Id { get; set; }

    public DateTime NgayTao { get; set; }

    public bool? IsTrangThai { get; set; }

    public Guid? NguoiNhanId { get; set; }

    public Guid? QuanLyThuId { get; set; }

    public string Action { get; set; } = null!;

    public Guid? NguoiThaoTacId { get; set; }

    public string? LyDoTraVe { get; set; }
}
