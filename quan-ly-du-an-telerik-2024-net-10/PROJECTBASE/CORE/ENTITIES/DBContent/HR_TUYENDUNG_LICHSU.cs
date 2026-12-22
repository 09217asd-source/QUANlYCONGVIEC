using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_TUYENDUNG_LICHSU
{
    public Guid Id { get; set; }

    public Guid UngVienId { get; set; }

    public byte? TuBuoc { get; set; }

    public byte DenBuoc { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public virtual HR_TUYENDUNG_UNGVIEN UngVien { get; set; } = null!;
}
