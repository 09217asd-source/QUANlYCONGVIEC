using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_CONGVIECTRONGGIAIDOAN
{
    public Guid Id { get; set; }

    public string? Ma { get; set; }

    public string TenGoi { get; set; } = null!;

    public Guid GiaiDoanId { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public int Sort { get; set; }

    /// <summary>
    /// Chỉ lấy số hóa, chinh lý cho chí phí dự án của chị Hiền
    /// </summary>
    public bool IsSoHoaChinhLy { get; set; }
}
