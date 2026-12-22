using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_NOIDUNGYEUCAU
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string? PhongBan { get; set; }

    public string PhanHe { get; set; } = null!;

    public string NoiDung { get; set; } = null!;

    public Guid NguoiYeuCauId { get; set; }

    public DateTime NgayYeuCau { get; set; }

    public int DoUuTienId { get; set; }

    public int? TinhTrangId { get; set; }

    public DateTime? NgayXuLy { get; set; }

    public Guid? NguoiXuLyId { get; set; }

    // SLA (phase 10): phản hồi lần đầu + kênh tiếp nhận
    public DateTime? NgayPhanHoi { get; set; }

    public string? KenhTiepNhan { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
