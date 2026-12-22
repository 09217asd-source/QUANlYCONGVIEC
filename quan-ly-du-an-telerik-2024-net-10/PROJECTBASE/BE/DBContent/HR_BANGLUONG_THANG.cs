using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_BANGLUONG_THANG
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public decimal SoNgayCongChuan { get; set; }

    public decimal SoNgayCongThucTe { get; set; }

    public decimal LuongHopDong { get; set; }

    public decimal LuongTinhLuong { get; set; }

    public decimal LuongTheoNgayCong { get; set; }

    public decimal PhuCapAnTrua { get; set; }

    public decimal PhuCapChuyenCan { get; set; }

    public decimal PhuCapDienThoai { get; set; }

    public decimal PhuCapVanPhongPham { get; set; }

    public decimal PhuCapXangXe { get; set; }

    public decimal PhuCapCongTacPhiThuongXuyen { get; set; }

    public decimal PhuCapKhac { get; set; }

    public decimal OvertimeAmount { get; set; }

    public decimal KpiAmount { get; set; }

    public decimal ThuongKhac { get; set; }

    public decimal TongThuNhap { get; set; }

    public decimal BhxhNlD { get; set; }

    public decimal BhytNlD { get; set; }

    public decimal BhtnNlD { get; set; }

    public decimal CongDoanNlD { get; set; }

    public decimal TongBaoHiemNlD { get; set; }

    public decimal ThuNhapChiuThue { get; set; }

    public decimal ThuNhapTinhThue { get; set; }

    public decimal ThueTncn { get; set; }

    public decimal TamUng { get; set; }

    public decimal KhauTruKhac { get; set; }

    public decimal ThucLinh { get; set; }

    public decimal? KpiFactor { get; set; }

    public decimal? KpiBaseAmount { get; set; }

    public int TrangThaiDuyet { get; set; }

    public string? GhiChu { get; set; }

    public DateTime? NgayChotLuong { get; set; }

    public string? NguoiChotLuong { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public decimal PhuCapDocHai { get; set; }

    public int? SoThangLamViec { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
