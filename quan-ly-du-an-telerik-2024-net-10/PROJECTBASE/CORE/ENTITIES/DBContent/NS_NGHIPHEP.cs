using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NS_NGHIPHEP
{
    public Guid Id { get; set; }

    public Guid UserId { get; set; }

    public DateTime TuNgay { get; set; }

    public DateTime DenNgay { get; set; }

    public string LyDo { get; set; } = null!;

    public double GioHuongLuong { get; set; }

    public double GioKhongHuongLuong { get; set; }

    public string? GhiChu { get; set; }

    public Guid LoaiPhepId { get; set; }

    /// <summary>
    /// 0: Chưa duyệt, 1: ChoDuyet, 2: Đã duyệt, 3: Không duyệt
    /// </summary>
    public int TrangThaiDuyetId { get; set; }

    public string? GhiChuDuyet { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public DateTime? NgayDuyet { get; set; }

    public string? NguoiDuyet { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsActived { get; set; }

    public Guid? DonViId { get; set; }
}
