using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAICHINH_QUANLYCHI
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public int? PhuongThucThanhToan { get; set; }

    public decimal? ThanhToanTienMat { get; set; }

    public decimal? ThanhToanChuyenKhoan { get; set; }

    public decimal? TongTien { get; set; }

    public string? LyDo { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public string? MaPhieuThu { get; set; }

    public DateTime? NgayThu { get; set; }

    public Guid? LyDoId { get; set; }

    public Guid? ChungTuId { get; set; }

    public Guid? PhanLoaiThuChiId { get; set; }

    public Guid? TaiKhoanChuyenId { get; set; }

    public Guid? NguoiDuyetId { get; set; }

    public string? NoiDungChi { get; set; }

    public string? MoTaChiTiet { get; set; }

    public string? SoTienBangChu { get; set; }

    public bool? IsHoaDonVAT { get; set; }

    public string? SoPhieu { get; set; }

    public Guid? NguoiNhanTienId { get; set; }

    public DateTime? NgayChungTu { get; set; }

    public bool? IsDuyet { get; set; }

    public Guid? NguoiXacNhanId { get; set; }

    /// <summary>
    /// 1 - Chứng từ, 2 - Tạm ứng, 3 - Thanh toán tạm ứng, 4 - Đề nghị thanh toán
    /// </summary>
    public int? LoaiPhieuThuId { get; set; }

    public int? LoaiPhieuChiId { get; set; }

    public string? SoHopDong { get; set; }

    public Guid? HangMucChiPhiId { get; set; }

    /// <summary>
    /// 1: Chi phí dự án, 2: Chi phí quản lý, 3: Quỹ công ty...
    /// </summary>
    public int? NguonChiId { get; set; }

    public double? TongTienTruocThue { get; set; }

    public double? TienThueVAT { get; set; }

    public Guid? DonViId { get; set; }
}
