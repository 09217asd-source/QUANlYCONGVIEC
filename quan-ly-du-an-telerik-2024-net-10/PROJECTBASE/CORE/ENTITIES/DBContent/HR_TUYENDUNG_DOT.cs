using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_TUYENDUNG_DOT
{
    public Guid Id { get; set; }

    public string Ma { get; set; } = null!;

    public string TieuDe { get; set; } = null!;

    public Guid? ChucVuId { get; set; }

    public Guid? PhongBanId { get; set; }

    public int SoLuong { get; set; }

    public DateOnly? HanNop { get; set; }

    public decimal? MucLuongTu { get; set; }

    public decimal? MucLuongDen { get; set; }

    public string? MoTa { get; set; }

    public byte TrangThai { get; set; }

    public Guid? NguoiPhuTrachId { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<HR_TUYENDUNG_UNGVIEN> HR_TUYENDUNG_UNGVIENs { get; set; } = new List<HR_TUYENDUNG_UNGVIEN>();
}
