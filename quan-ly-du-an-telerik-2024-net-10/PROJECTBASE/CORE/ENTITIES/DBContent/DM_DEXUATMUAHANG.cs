using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DM_DEXUATMUAHANG
{
    public Guid Id { get; set; }

    public string SoDeXuat { get; set; } = null!;

    public DateTime NgayDeXuat { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid NguoiDeNghiId { get; set; }

    public Guid? PhongBanId { get; set; }

    public string TieuDe { get; set; } = null!;

    public string? LyDo { get; set; }

    public DateOnly? NgayCanHang { get; set; }

    public byte DoUuTien { get; set; }

    public Guid? HangMucChiPhiId { get; set; }

    public Guid? NhaCungCapId { get; set; }

    public decimal TongTien { get; set; }

    public byte TrangThaiId { get; set; }

    public int Level { get; set; }

    public Guid? NguoiXacNhanId { get; set; }

    public Guid? TruongPhongId { get; set; }

    public Guid? KeToanId { get; set; }

    public Guid? TongGiamDocId { get; set; }

    public bool IsDuyet { get; set; }

    public Guid? NguoiDuyetId { get; set; }

    public DateTime? NgayDuyet { get; set; }

    public Guid? PhieuChiId { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual DM_DEXUATMUAHANG_BAOGIum? DM_DEXUATMUAHANG_BAOGIum { get; set; }

    public virtual ICollection<DM_DEXUATMUAHANG_CHITIET> DM_DEXUATMUAHANG_CHITIETs { get; set; } = new List<DM_DEXUATMUAHANG_CHITIET>();

    public virtual ICollection<DM_DEXUATMUAHANG_DINHKEM> DM_DEXUATMUAHANG_DINHKEMs { get; set; } = new List<DM_DEXUATMUAHANG_DINHKEM>();

    public virtual ICollection<DM_DEXUATMUAHANG_LICHSU> DM_DEXUATMUAHANG_LICHSUs { get; set; } = new List<DM_DEXUATMUAHANG_LICHSU>();
}
