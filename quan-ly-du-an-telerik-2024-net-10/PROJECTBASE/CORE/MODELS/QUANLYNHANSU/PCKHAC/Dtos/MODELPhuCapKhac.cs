using MODELS.BASE;
using System;
using System.Collections.Generic;

namespace MODELS.QUANLYNHANSU.PCKHAC.Dtos
{
    public class MODELPhuCapKhac : MODELBase
    {
        public Guid Id { get; set; }
        public Guid LoaiPhuCapId { get; set; }
        public string? TenLoaiPhuCap { get; set; }
        public string NoiDung { get; set; } = string.Empty;
        public long IsDinhKy { get; set; }
        public DateTime? NgayThucHien { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public double ThanhTien { get; set; }
        public int SoLuongNhanSu { get; set; }
        public string? GhiChu { get; set; }
        public List<MODELPhuCapKhacChiTiet>? ChiTiets { get; set; }
    }
}
