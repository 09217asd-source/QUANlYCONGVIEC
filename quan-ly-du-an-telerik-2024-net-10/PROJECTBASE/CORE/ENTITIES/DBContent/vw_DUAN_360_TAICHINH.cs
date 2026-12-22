using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class vw_DUAN_360_TAICHINH
{
    public Guid DuAnId { get; set; }

    public string? MaDuAn { get; set; }

    public string TenDuAn { get; set; } = null!;

    public string? ChuDauTu { get; set; }

    public double? GiaTriHD { get; set; }

    public double? TongDuToan { get; set; }

    public double? TienDoDuAn { get; set; }

    public double? TongGiaTriHopDong { get; set; }

    public int? SoGoiThau { get; set; }

    public double? TongDuToanChiTiet { get; set; }

    public double? TongNghiemThuKL { get; set; }

    public double? TongVonKeHoach { get; set; }

    public double? TongDaGiaiNgan { get; set; }

    public double? TongKeHoachThanhToan { get; set; }

    public double? TongDaThanhToan { get; set; }

    public double? TienDoTrungBinh { get; set; }

    public int? SoRuiRoMo { get; set; }

    public int? SoHoSoChuaDu { get; set; }
}
