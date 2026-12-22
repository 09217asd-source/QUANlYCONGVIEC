using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string VaiTro { get; set; } = null!;

    public Guid DonViId { get; set; }

    public int CachGoi { get; set; }

    public string HoVaTen { get; set; } = null!;

    public Guid ChucVuId { get; set; }

    public int? SapXep { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
