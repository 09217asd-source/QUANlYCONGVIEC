using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DIEMTHANG_KHIEUNAI
{
    public Guid Id { get; set; }

    public Guid DiemThangId { get; set; }

    public string NoiDung { get; set; } = null!;

    public byte TrangThai { get; set; }

    public string? PhanHoi { get; set; }

    public string NguoiGui { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public string? NguoiXuLy { get; set; }

    public DateTime? NgayXuLy { get; set; }

    public virtual HR_DIEMTHANG DiemThang { get; set; } = null!;
}
