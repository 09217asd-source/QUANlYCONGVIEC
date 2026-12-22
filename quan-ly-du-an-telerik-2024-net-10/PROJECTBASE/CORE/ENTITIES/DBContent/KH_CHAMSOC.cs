using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KH_CHAMSOC
{
    public Guid Id { get; set; }

    public Guid ChuDauTuId { get; set; }

    public Guid? CoHoiId { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? NguoiLienHeId { get; set; }

    public byte LoaiId { get; set; }

    public DateTime ThoiGian { get; set; }

    public string TieuDe { get; set; } = null!;

    public string? NoiDung { get; set; }

    public string? KetQua { get; set; }

    public byte? MucHaiLong { get; set; }

    public DateTime? NgayHenTiep { get; set; }

    public Guid NguoiPhuTrachId { get; set; }

    public bool IsHoanThanh { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DM_CHUDAUTU ChuDauTu { get; set; } = null!;

    public virtual KH_COHOI? CoHoi { get; set; }

    public virtual KH_NGUOILIENHE? NguoiLienHe { get; set; }
}
