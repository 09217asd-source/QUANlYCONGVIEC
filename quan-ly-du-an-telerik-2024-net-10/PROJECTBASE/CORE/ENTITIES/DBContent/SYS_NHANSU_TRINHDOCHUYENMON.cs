using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class SYS_NHANSU_TRINHDOCHUYENMON
{
    public int Id { get; set; }

    public string? Ma { get; set; }

    public string TenGoi { get; set; } = null!;

    /// <summary>
    /// Ngày tạo 
    /// </summary>
    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    /// <summary>
    /// Ngày sửa (lần cuối)
    /// </summary>
    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    /// <summary>
    /// Ngày xóa
    /// </summary>
    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    /// <summary>
    /// Cho biết dòng dữ liệu bị xóa hay không (0: chưa bị xóa; 1: bị xóa)
    /// </summary>
    public bool IsDeleted { get; set; }

    public string? GhiChu { get; set; }
}
