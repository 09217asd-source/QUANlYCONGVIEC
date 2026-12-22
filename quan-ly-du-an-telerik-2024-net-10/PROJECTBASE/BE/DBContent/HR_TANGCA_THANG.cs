using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_TANGCA_THANG
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public decimal MucLuongCB { get; set; }

    public decimal SoNgayCongChuan { get; set; }

    public decimal MucLuongGio { get; set; }

    public decimal SoGioOT { get; set; }

    public decimal ThanhTienOTThuong { get; set; }

    public decimal TangThemOTThuong { get; set; }

    public decimal SoGioOTWeekend { get; set; }

    public decimal ThanhTienOTWeekend { get; set; }

    public decimal TangThemOTWeekend { get; set; }

    public decimal TongThanhTien { get; set; }

    public decimal TongTangThem { get; set; }

    public decimal TongThucLanh { get; set; }

    public int TrangThaiDuyet { get; set; }

    public DateTime? NgayDuyet { get; set; }

    public string? NguoiDuyet { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
