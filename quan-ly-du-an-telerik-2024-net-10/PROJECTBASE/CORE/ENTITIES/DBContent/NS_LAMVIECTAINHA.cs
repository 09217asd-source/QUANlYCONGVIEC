using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NS_LAMVIECTAINHA
{
    public Guid Id { get; set; }

    public Guid UserId { get; set; }

    public DateTime ThoiGian { get; set; }

    public string LyDo { get; set; } = null!;

    public string? GhiChu { get; set; }

    /// <summary>
    /// 0: Chưa gửi, 1: Chờ duyệt, 2: Đã duyệt, 3: Không duyệt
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

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? DonViId { get; set; }
}
