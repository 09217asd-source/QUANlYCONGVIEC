using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUANLYXE
{
    public Guid Id { get; set; }

    public Guid QuanLyId { get; set; }

    public string? TenXe { get; set; }

    public string? BienSoXe { get; set; }

    public DateTime? HanDangKiem { get; set; }

    public DateTime? HanBaoDuong { get; set; }

    public DateTime? ThoiGianDi { get; set; }

    public DateTime? ThoiGianVe { get; set; }

    public DateTime? NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public string? ThongTinXe { get; set; }
}
