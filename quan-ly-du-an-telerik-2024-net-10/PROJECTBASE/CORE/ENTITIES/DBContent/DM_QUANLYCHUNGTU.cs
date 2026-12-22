using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_QUANLYCHUNGTU
{
    public Guid Id { get; set; }

    public DateTime? NgayChungTu { get; set; }

    public string? TenNguoiMuaBan { get; set; }

    public double? SoTienTruocThue { get; set; }

    public double? SoTienThue { get; set; }

    public double? TongSoTienSauThue { get; set; }

    public string? ThongTinNguoiGiaoDich { get; set; }

    public double? SoTien { get; set; }

    public string? TenTaiSan { get; set; }

    public string? LyDo { get; set; }

    public string? DonViTinh { get; set; }

    public double? DonGia { get; set; }

    public int? SoLuong { get; set; }

    public double? TongSoTien { get; set; }

    public int LoaiChungTuId { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool isActived { get; set; }

    public bool isDeleted { get; set; }

    public string? NoiDung { get; set; }

    public string? SoChungTu { get; set; }
}
