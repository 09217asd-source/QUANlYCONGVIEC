using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUANLYTAMUNG_LICHSU
{
    public Guid Id { get; set; }

    public DateTime NgayTao { get; set; }

    public bool? IsTrangThai { get; set; }

    public Guid? NguoiNhanId { get; set; }

    public Guid? QuanLyTamUngId { get; set; }

    public string? Action { get; set; }

    public Guid? NguoiThaoTacId { get; set; }

    public string? LyDoTraVe { get; set; }
}
