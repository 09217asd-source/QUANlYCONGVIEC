using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DUAN_QUANLYCONGVIEC
{
    public Guid Id { get; set; }

    public string TenCongViec { get; set; } = null!;

    public Guid DuAnId { get; set; }

    public Guid? GiaiDoanId { get; set; }

    public Guid? CongViecGiaiDoanId { get; set; }

    public Guid? CongViecLienQuanId { get; set; }

    public string? GhiChu { get; set; }

    public Guid? NguoiThucHienId { get; set; }

    public Guid? NguoiKiemTraId { get; set; }

    public Guid? AssignTo { get; set; }

    public int TrangThaiId { get; set; }

    public DateTime? DuKienTuNgay { get; set; }

    public DateTime? DuKienDenNgay { get; set; }

    /// <summary>
    /// Tính theo giờ
    /// </summary>
    public double? GioCongDuKien { get; set; }

    public DateTime? ThucTeTuNgay { get; set; }

    public DateTime? ThucTeDenNgay { get; set; }

    public double? SoGioThucTe { get; set; }

    /// <summary>
    /// Tính theo giờ
    /// </summary>
    public double? ThoiGianTest { get; set; }

    public double? TongThoiGianThucHien { get; set; }

    public double? TienDo { get; set; }

    public string? KetQuaCongViec { get; set; }

    public string? HuongDanSuDungNhanh { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? ParentId { get; set; }

    public DateTime? NgayHoanThanh { get; set; }

    public double? SoGioCong { get; set; }

    public bool IsXacNhan { get; set; }

    public int? IsKeHoach { get; set; }

    public Guid? SenderId { get; set; }

    public Guid? YeuCauId { get; set; }

    public decimal? LAT { get; set; }

    public decimal? LON { get; set; }

    public virtual TAIKHOAN? AssignToNavigation { get; set; }

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;

    public virtual ICollection<HR_DANHGIA_PHUCKHAO> HR_DANHGIA_PHUCKHAOs { get; set; } = new List<HR_DANHGIA_PHUCKHAO>();

    public virtual TAIKHOAN? NguoiKiemTra { get; set; }

    public virtual TAIKHOAN? NguoiThucHien { get; set; }
}
