using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DM_QUANLYTHANHTOANTAMUNG
{
    public Guid Id { get; set; }

    public double? SoTienThanhToanTamUng { get; set; }

    public double? SoTienTamUngKyTruoc { get; set; }

    public double? SoTienThanhToanTamUngDeNghi { get; set; }

    public double? SoTienThanhToanTamUngThua { get; set; }

    public double? SoTienThanhToanTamUngBoXung { get; set; }

    public string? SoTienThanhToanTamUng_Chu { get; set; }

    public DateTime NgayTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool isActived { get; set; }

    public bool isDeleted { get; set; }

    public string? NguoiDeNghi { get; set; }

    public string? LyDo { get; set; }

    public bool IsDuyet { get; set; }

    public string? NoiDung { get; set; }

    public string? SoThanhToanTamUng { get; set; }

    public DateTime? NgayThanhToanTamUng { get; set; }

    public string? GhiChu { get; set; }

    public Guid? TongGiamDocId { get; set; }

    public Guid? TruongPhongId { get; set; }

    public string? BoPhan { get; set; }

    public Guid? NguoiDuyetId { get; set; }

    public string? ChungTu { get; set; }

    public Guid? KeToanId { get; set; }

    public int? TrangThaiThuHoiId { get; set; }

    public bool? IsTrangThai { get; set; }

    public Guid? NguoiXacNhanId { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? TamUngId { get; set; }

    public int Level { get; set; }

    public virtual DUAN_QUANLYDUAN? DuAn { get; set; }

    public virtual DM_QUANLYTAMUNG? TamUng { get; set; }
}
