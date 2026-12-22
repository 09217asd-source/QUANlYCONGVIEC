using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DIEMTHANG_DIEUCHINH
{
    public Guid Id { get; set; }

    public Guid TaiKhoanId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public string Truong { get; set; } = null!;

    public decimal? GiaTriCu { get; set; }

    public decimal GiaTriMoi { get; set; }

    public string LyDo { get; set; } = null!;

    public byte TrangThai { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string? NguoiPhucHoi { get; set; }

    public DateTime? NgayPhucHoi { get; set; }

    public string? LyDoPhucHoi { get; set; }
}
