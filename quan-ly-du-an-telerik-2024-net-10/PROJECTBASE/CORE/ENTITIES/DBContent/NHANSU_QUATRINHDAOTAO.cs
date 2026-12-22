using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_QUATRINHDAOTAO
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public string? TruongDaoTao { get; set; }

    public string? ChuyenNganhDaoTao { get; set; }

    public DateTime? TuNgay { get; set; }

    public DateTime? DenNgay { get; set; }

    public Guid? HinhThucId { get; set; }

    public string? VanBangChungChi { get; set; }

    public DateTime? NgayCapBangTotNghiep { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
