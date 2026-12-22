using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_PHANBO_CHIPHINHANSU
{
    public Guid Id { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public Guid? NhanSuId { get; set; }

    public Guid? TaiKhoanId { get; set; }

    public Guid? DuAnId { get; set; }

    public string Loai { get; set; } = null!;

    public double SoGio { get; set; }

    public double? TongGioThang { get; set; }

    public double? GioChuan { get; set; }

    public decimal? ChiPhiLuong { get; set; }

    public decimal? ChiPhiBHCongTy { get; set; }

    public decimal? TongChiPhiThang { get; set; }

    public decimal? DonGiaGio { get; set; }

    public decimal ChiPhiPhanBo { get; set; }

    public string? NguonChiPhi { get; set; }

    public bool IsKhoa { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public bool IsDeleted { get; set; }
}
