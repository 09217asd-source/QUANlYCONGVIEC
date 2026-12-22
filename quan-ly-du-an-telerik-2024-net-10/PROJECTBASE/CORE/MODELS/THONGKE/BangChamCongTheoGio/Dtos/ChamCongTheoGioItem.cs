using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.BangChamCongTheoGio.Dtos
{
    public class ChamCongTheoGioItem
    {
        public string UserCode { get; set; }
        public string FullName { get; set; }
        public Dictionary<string, string> Days { get; set; } // key = "01","02",..., value = "08:00 - 17:00" hoặc "00:00 - 00:00"
    }
}
