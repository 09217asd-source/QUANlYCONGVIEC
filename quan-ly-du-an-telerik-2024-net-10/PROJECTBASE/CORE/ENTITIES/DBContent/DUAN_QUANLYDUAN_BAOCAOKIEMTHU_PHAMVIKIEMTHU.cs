using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string NhomYeuCauKiemThu { get; set; } = null!;

    public string YeuCauCuThe { get; set; } = null!;

    public string PhamViKiemThu { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
