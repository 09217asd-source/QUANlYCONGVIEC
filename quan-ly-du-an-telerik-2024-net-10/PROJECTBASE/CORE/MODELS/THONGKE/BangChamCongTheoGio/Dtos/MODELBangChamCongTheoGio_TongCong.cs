using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.BangChamCongTheoGio.Dtos
{
    public class MODELBangChamCongTheoGio_TongCong
    {
        public string? TT { get; set; }
        public Guid? ToLamViecId { get; set; }
        public Guid? NhanSuId { get; set; }
        public string? HoTen { get; set; }
        public string? SoThe { get; set; }
        public int? GioVao { get; set; }
        public int? GioRa { get; set; }
        public int? TongCong { get; set; }
        public bool IsNhom { get; set; } = false;
        public decimal? TongGioLam { get; set; }
    }
}
