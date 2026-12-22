using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.LIENTHONG.Dtos
{
    public class MODELDataChamCong_KetQua
    {
        public string HoTen { get; set; } = string.Empty;
        public DateTime? GioVao { get; set; }
        public DateTime? GioRa { get; set; }

        /// <summary>
        /// Chấm vào/ra
        /// </summary>
        public bool IsCheckIn { get; set; } = true;
    }
}
