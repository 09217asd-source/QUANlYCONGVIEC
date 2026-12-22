using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class NHANSU_NUOCNGOAI_DADI
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public string? SoQuyetDinh { get; set; }

    public DateTime? NgayQuyetDinh { get; set; }

    public int? QuocGiaId { get; set; }

    public DateTime? NgayDi { get; set; }

    public DateTime? NgayVe { get; set; }

    public int? TongSoNgay { get; set; }

    /// <summary>
    /// 1: Việc riêng, 2: Công tác/học tập, 3: Theo đoàn
    /// </summary>
    public int? MucDichId { get; set; }

    public Guid? NhomChucDanhId { get; set; }

    public bool IsViecRieng { get; set; }

    public string? MoTa { get; set; }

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
