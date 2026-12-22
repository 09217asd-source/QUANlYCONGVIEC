using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYVANBAN_LUANCHUYEN
{
    public Guid Id { get; set; }

    public Guid VanBanId { get; set; }

    public Guid? NguoiGuiId { get; set; }

    public Guid? NguoiNhanId { get; set; }

    public string? NoiDungChuyen { get; set; }

    public int TrangThai { get; set; }

    public string? YKienXuLy { get; set; }

    public int ThuTu { get; set; }

    public DateTime NgayChuyen { get; set; }

    public DateTime? NgayNhan { get; set; }

    public DateTime? NgayXuLy { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }

    public bool IsDeleted { get; set; }
}
