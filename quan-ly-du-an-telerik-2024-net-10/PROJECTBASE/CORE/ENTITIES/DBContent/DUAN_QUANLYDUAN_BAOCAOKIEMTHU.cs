using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_BAOCAOKIEMTHU
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string? SoHopDong { get; set; }

    public string? MucDichKiemThu { get; set; }

    public string? CongCuKiemThu { get; set; }

    public string? MoiTruongKiemThu { get; set; }

    public string? KetQuaKiemThu { get; set; }

    public string? PhuLuc { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
