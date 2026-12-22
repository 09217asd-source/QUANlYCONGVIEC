using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class QLBH_BANHANG_CHITIET
{
    public Guid Id { get; set; }

    public Guid BanHangId { get; set; }

    public Guid HangHoaId { get; set; }

    public int SoLuong { get; set; }

    public double GiaVon { get; set; }

    public double DonGiaBan { get; set; }

    public double ThanhTien { get; set; }

    public double LoiNhuan { get; set; }

    public string? PhieuNhapId { get; set; }

    public string? DonViTinh { get; set; }
}
