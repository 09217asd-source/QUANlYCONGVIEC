using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_VITRICONGTAC
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int LoaiLuanChuyenId { get; set; }

    public Guid? Tu_DonViId { get; set; }

    public Guid? Den_DonViId { get; set; }

    public Guid? Tu_PhongBanId { get; set; }

    public Guid? Tu_ChucDanhId { get; set; }

    public Guid? Den_PhongBanId { get; set; }

    public Guid? Den_ChucDanhId { get; set; }

    public DateTime? TuNgay { get; set; }

    public DateTime? DenNgay { get; set; }

    public string? SoQuyetDinh { get; set; }

    public DateTime? NgayQuyetDinh { get; set; }

    public string? NoiDungVanBan { get; set; }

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
