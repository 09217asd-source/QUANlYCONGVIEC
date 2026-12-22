using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_QUANLYKHENTHUONGKYLUAT
{
    public Guid Id { get; set; }

    public string NhanSuId { get; set; } = null!;

    /// <summary>
    /// 0: Khen thưởng, 1: Kỷ luật
    /// </summary>
    public int LoaiQuyetDinhId { get; set; }

    public string SoQuyetDinh { get; set; } = null!;

    public DateTime NgayQuyetDinh { get; set; }

    public string NguoiKy { get; set; } = null!;

    public Guid? ChucVuNguoiKyId { get; set; }

    public string? CanCuPhapLy { get; set; }

    public string? LyDoKhenThuong { get; set; }

    public string? ThanhTichDatDuoc { get; set; }

    public Guid? HinhThucId { get; set; }

    public Guid? DanhHieuId { get; set; }

    public DateTime? NgayKhenThuong { get; set; }

    public double? NguonKinhPhi { get; set; }

    public string? HanhViViPham { get; set; }

    /// <summary>
    /// 0: Thấp, 1: Trung bình, 2: Cao
    /// </summary>
    public int? MucDoViPhamId { get; set; }

    public string? HinhThucKyLuat { get; set; }

    public DateTime? THKyLuat_TuNgay { get; set; }

    public DateTime? THKyLuat_DenNgay { get; set; }

    public string? BienPhapKhacPhuc { get; set; }

    public string? NguonGoc { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
