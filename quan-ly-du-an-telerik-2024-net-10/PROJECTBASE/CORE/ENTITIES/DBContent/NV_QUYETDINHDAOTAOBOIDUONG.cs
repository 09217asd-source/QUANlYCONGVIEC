using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NV_QUYETDINHDAOTAOBOIDUONG
{
    public Guid Id { get; set; }

    public string SoQuyetDinh { get; set; } = null!;

    public DateTime NgayQuyetDinh { get; set; }

    public string LopDaoTao { get; set; } = null!;

    public string? NoiDaoTao { get; set; }

    public DateTime? TuNgay { get; set; }

    public DateTime? DenNgay { get; set; }

    public int? SoNgay { get; set; }

    public double? KinhPhi { get; set; }

    public int? LoaiKhoaHocId { get; set; }

    /// <summary>
    /// 0. Trực tiếp, 1. Trực tuyến
    /// </summary>
    public int HinhThucId { get; set; }

    public string? VanBangChungChi { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
