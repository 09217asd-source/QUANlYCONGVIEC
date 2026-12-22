using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_YKIENPHONGBAN
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string PhongBan { get; set; } = null!;

    public string PhanHe { get; set; } = null!;

    public string NoiDung { get; set; } = null!;

    public DateTime? NgayYeuCau { get; set; }

    /// <summary>
    /// 1. High, 2. Medium, 3. Low
    /// </summary>
    public int? DoUuTienId { get; set; }

    /// <summary>
    /// 1. Đang thực hiện, 2. Đã xử lý, 3. Hoàn thành, 4. Đã publish, 5. Lỗi, 6. Bổ xung yêu cầu
    /// </summary>
    public int? TienDoId { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
