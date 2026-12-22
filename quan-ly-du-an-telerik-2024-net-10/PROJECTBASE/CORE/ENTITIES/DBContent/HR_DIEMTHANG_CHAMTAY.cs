using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DIEMTHANG_CHAMTAY
{
    public Guid Id { get; set; }

    public Guid TaiKhoanId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public string Loai { get; set; } = null!;

    public string TieuChi { get; set; } = null!;

    public int SoLan { get; set; }

    public byte? Bac { get; set; }

    public decimal Diem { get; set; }

    public Guid? CongViecId { get; set; }

    public string? GhiChu { get; set; }

    public string NguoiCham { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public bool IsDeleted { get; set; }
}
