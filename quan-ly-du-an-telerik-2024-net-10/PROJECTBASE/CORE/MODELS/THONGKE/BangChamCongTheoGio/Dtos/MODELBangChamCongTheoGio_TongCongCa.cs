using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.BangChamCongTheoGio.Dtos
{
    public class MODELBangChamCongTheoGio_TongCongCa
    {
        public int? TongCong { get; set; }
        public Guid? NhanSuId { get; set; }
        public Guid? ToLamViecId { get; set; }
        public string? SoThe { get; set; }
    }
}
