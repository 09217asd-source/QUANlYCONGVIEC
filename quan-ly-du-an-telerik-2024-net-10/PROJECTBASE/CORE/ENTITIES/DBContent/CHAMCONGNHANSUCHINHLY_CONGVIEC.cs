using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class CHAMCONGNHANSUCHINHLY_CONGVIEC
{
    public Guid Id { get; set; }

    public Guid? ChamCongId { get; set; }

    public Guid? CongViecId { get; set; }

    public double? TGian { get; set; }

    public string? Loai { get; set; }

    public string? NoiDung { get; set; }

    public double? KLuong { get; set; }

    public double? OT_TGian { get; set; }

    public string? OT_Loai { get; set; }

    public string? OT_NoiDung { get; set; }

    public double? OT_KLuong { get; set; }

    public string? DinhMuc { get; set; }

    public double? DonVi { get; set; }

    public double? DonVi_GioCong { get; set; }

    public double? TienThuongThem { get; set; }

    public double? MucCong { get; set; }

    public double? ThanhTien { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsDieuChinh { get; set; }
}
