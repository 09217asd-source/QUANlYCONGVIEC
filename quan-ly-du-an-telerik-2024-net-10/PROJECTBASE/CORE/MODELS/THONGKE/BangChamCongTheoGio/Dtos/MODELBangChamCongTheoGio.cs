using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.BangChamCongTheoGio.Dtos
{
    public class MODELBangChamCongTheoGio 
    {
        public List<MODELBangChamCongTheoGio_ChiTiet> ListChiTiet{ get; set; } = new List<MODELBangChamCongTheoGio_ChiTiet>();
        public List<MODELBangChamCongTheoGio_TongCong> ListTongCong { get; set; } = new List<MODELBangChamCongTheoGio_TongCong>();

        public List<MODELBangChamCongTheoGio_TongCongCa> ListTongCa { get; set; } = new List<MODELBangChamCongTheoGio_TongCongCa>();
        public string? MaNhanSu { get; set; }
    }
}
