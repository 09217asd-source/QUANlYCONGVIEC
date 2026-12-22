using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_THUONGNAM_QUY
{
    public Guid Id { get; set; }

    public int Nam { get; set; }

    public Guid? DuAnId { get; set; }

    public decimal LaiLo { get; set; }

    public decimal TyLeTrich { get; set; }

    public decimal SoTienQuy { get; set; }

    public decimal TongDiem { get; set; }

    public byte TrangThai { get; set; }

    public DateTime? NgayTinh { get; set; }

    public string? NguoiChot { get; set; }

    public DateTime? NgayChot { get; set; }

    public virtual ICollection<HR_THUONGNAM_CANHAN> HR_THUONGNAM_CANHANs { get; set; } = new List<HR_THUONGNAM_CANHAN>();
}
