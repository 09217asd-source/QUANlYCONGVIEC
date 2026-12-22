using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_BANGCHAMCONG_THANG
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public decimal SoNgayCongChuan { get; set; }

    public decimal SoNgayCongThucTe { get; set; }

    public decimal SoNgayPhepNam { get; set; }

    public decimal SoNgayPhepKhongLuong { get; set; }

    public decimal SoNgayNghiLe { get; set; }

    public int DiMuonVeSomPhut { get; set; }

    public bool CoViPhamNoiQuy { get; set; }

    public decimal SoGioOtThuong { get; set; }

    public decimal SoGioOtNghi { get; set; }

    public decimal SoGioOtLe { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
