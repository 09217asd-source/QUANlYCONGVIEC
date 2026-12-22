using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KH_COHOI
{
    public Guid Id { get; set; }

    public string MaCoHoi { get; set; } = null!;

    public string TenCoHoi { get; set; } = null!;

    public Guid ChuDauTuId { get; set; }

    public Guid? NguoiLienHeId { get; set; }

    public Guid? LoaiDuAnId { get; set; }

    public decimal GiaTriDuKien { get; set; }

    public decimal ChiPhiDuKien { get; set; }

    public int GiaiDoanId { get; set; }

    public byte? XacSuat { get; set; }

    public string? NguonKhach { get; set; }

    public string? DoiThu { get; set; }

    public DateOnly? NgayDuKienKy { get; set; }

    public Guid NguoiPhuTrachId { get; set; }

    public string? NoiDung { get; set; }

    public DateTime? NgayDong { get; set; }

    public string? LyDoThua { get; set; }

    public Guid? DuAnId { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DM_CHUDAUTU ChuDauTu { get; set; } = null!;

    public virtual SYS_GIAIDOANCOHOI GiaiDoan { get; set; } = null!;

    public virtual ICollection<KH_BAOGIum> KH_BAOGIa { get; set; } = new List<KH_BAOGIum>();

    public virtual ICollection<KH_CHAMSOC> KH_CHAMSOCs { get; set; } = new List<KH_CHAMSOC>();

    public virtual ICollection<KH_COHOI_LICHSU> KH_COHOI_LICHSUs { get; set; } = new List<KH_COHOI_LICHSU>();

    public virtual KH_NGUOILIENHE? NguoiLienHe { get; set; }
}
