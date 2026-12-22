using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests
{
    public class PostChamCongTaiHienTruongRequest : BaseRequest
    {
        //public Guid CaLamViecId { get; set; }

        /// <summary>
        /// Vị trí chấm công: Vĩ độ (Latitude) (Sử dụng trong trường hợp checkin vị trí làm việc bằng điện thoại thông minh)
        /// </summary>
        public decimal? LAT { get; set; }

        /// <summary>
        /// Vị trí chấm công: Vĩ độ (Longitude) (Sử dụng trong trường hợp checkin vị trí làm việc bằng điện thoại thông minh)
        /// </summary>
        public decimal? LON { get; set; }
        public bool IsCheckIn { get; set; } = true;
        
    }
}
