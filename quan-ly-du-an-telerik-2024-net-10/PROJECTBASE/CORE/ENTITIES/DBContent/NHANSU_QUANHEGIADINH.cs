using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_QUANHEGIADINH
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int? MoiQuanHeId { get; set; }

    public string? HoTenNguoiThan { get; set; }

    public int? NamSinh { get; set; }

    public string? QueQuanNguoiThan { get; set; }

    public string? DiaChiThuongTru { get; set; }

    public string? NoiOHienTai { get; set; }

    public string? NgheNghiepNguoiThan { get; set; }

    public string? DonViCongTac { get; set; }

    public string? ChucDanhNguoiThan { get; set; }

    public string? ChucVuNguoiThan { get; set; }

    public string? QuaTrinhCongTac { get; set; }

    public string? CCCDNguoiThan { get; set; }

    public DateTime? NgayCap { get; set; }

    public string? NoiCap { get; set; }

    public bool LaDangVien { get; set; }

    public string? LichSuChinhTri { get; set; }

    public bool HasQuocTichVN { get; set; }

    public bool IsO_NuocNgoai { get; set; }

    public bool HasQuocTichNN { get; set; }

    public string? NuocDangO { get; set; }

    public DateTime? NgayDiNuocNgoai { get; set; }

    public DateTime? NgayVeNuocNgoai { get; set; }

    public string? MucDichNuocNgoai { get; set; }

    public bool IsLamViecToChucNN { get; set; }

    public string? NgheNghiepNuocNgoai { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
