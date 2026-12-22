using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYCONGVIEC_LICHSU
{
    public Guid Id { get; set; }

    public Guid CongViecId { get; set; }

    public int? TrangThaiCu { get; set; }

    public int? TrangThaiMoi { get; set; }

    public Guid? NguoiThucHienId { get; set; }

    public Guid? NguoiKiemTraId { get; set; }

    public Guid? NguoiXuLyLoiId { get; set; }

    public string? NoiDung { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime CreatedDate { get; set; }
}
