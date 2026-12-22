using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAIKHOAN_DONVI
{
    public Guid Id { get; set; }

    public Guid TaiKhoanId { get; set; }

    public Guid DonViId { get; set; }

    public Guid? VaiTroId { get; set; }

    public bool IsMacDinh { get; set; }

    public bool IsDangChon { get; set; }

    public bool IsXemTatCa { get; set; }

    public bool IsActived { get; set; }

    public DateTime? NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public virtual DM_DONVI DonVi { get; set; } = null!;

    public virtual TAIKHOAN TaiKhoan { get; set; } = null!;

    public virtual VAITRO? VaiTro { get; set; }
}
