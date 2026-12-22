using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos
{
    public class MODELChamCongTaiHienTruong
    {
        public Guid Id { get; set; }
        public string? HoTen { get; set; }
        public DateTime? GioVao { get; set; }
        public DateTime? GioRa { get; set; }
        public string? NgayThang { get; set; }
        public Guid CaLamViecId { get; set; }
        public string? TenCa {get;set;}
        /// <summary>
        /// Hình chụp tại hiện trường (vào)
        /// </summary>
        public string? HinhChupVao { get; set; }
        /// <summary>
        /// Hình chụp tại hiện trường (ra)
        /// </summary>
        public string? HinhChupRa { get; set; }

        public decimal? LAT { get; set; }

        public decimal? LON { get; set; }

        public decimal? LAT_RA { get; set; }

        public decimal? LON_RA { get; set; }
    }
}
