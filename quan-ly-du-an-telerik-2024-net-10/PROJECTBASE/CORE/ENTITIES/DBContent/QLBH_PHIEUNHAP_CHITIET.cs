using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class QLBH_PHIEUNHAP_CHITIET
{
    public Guid Id { get; set; }

    public Guid PhieuNhapId { get; set; }

    public Guid HangHoaId { get; set; }

    public int SoLuong { get; set; }

    public double DonGiaTinh { get; set; }

    public double ThanhTien { get; set; }

    public int? SoLuongTon { get; set; }
}
