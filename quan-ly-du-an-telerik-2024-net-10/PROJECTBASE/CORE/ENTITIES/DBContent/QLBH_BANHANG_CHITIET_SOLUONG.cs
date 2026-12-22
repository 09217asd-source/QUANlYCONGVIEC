using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class QLBH_BANHANG_CHITIET_SOLUONG
{
    public Guid BanHangId { get; set; }

    public int SoLuong { get; set; }

    public Guid PhieuNhapId { get; set; }

    public Guid? HangHoaId { get; set; }

    public Guid Id { get; set; }
}
