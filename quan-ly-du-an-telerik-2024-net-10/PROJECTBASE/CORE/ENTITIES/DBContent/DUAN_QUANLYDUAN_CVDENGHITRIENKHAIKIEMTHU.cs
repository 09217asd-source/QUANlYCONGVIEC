using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string? SoHopDong { get; set; }

    public string? LoiChao { get; set; }

    public string? TinhHinhThucHien { get; set; }

    public string? DeXuatKienNghi { get; set; }

    public string? PhuLuc { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
