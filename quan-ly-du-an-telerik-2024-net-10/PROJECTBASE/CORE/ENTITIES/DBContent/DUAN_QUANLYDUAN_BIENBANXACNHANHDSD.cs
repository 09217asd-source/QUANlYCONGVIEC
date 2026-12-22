using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_BIENBANXACNHANHDSD
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string? CanCuPhapLy { get; set; }

    public DateTime? ThoiGian { get; set; }

    public string? Tai { get; set; }

    public string? DiaChi { get; set; }

    public string? DoiTuongHangMucDaoTao { get; set; }

    public string? NoiDungHuongDan { get; set; }

    public string? KetLuan { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
