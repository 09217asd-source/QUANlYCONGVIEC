using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos
{
    public class MODELChamCong : MODELBase
    {
        public Guid Id { get; set; }

        /// <summary>
        /// Id nhân viên chấm công
        /// </summary>
        public Guid NhanVienId { get; set; }

        /// <summary>
        /// Ngày chấm công
        /// </summary>
        public DateTime NgayThang { get; set; }

        /// <summary>
        /// Id Ca làm việc
        /// </summary>
        public Guid CaLamViecId { get; set; }

        /// <summary>
        /// Giờ chấm công vào
        /// </summary>
        public DateTime? GioVao { get; set; }

        /// <summary>
        /// Giờ chấm công ra
        /// </summary>
        public DateTime? GioRa { get; set; }

        /// <summary>
        /// Vị trí chấm công: Vĩ độ (Latitude) (Sử dụng trong trường hợp checkin vị trí làm việc bằng điện thoại thông minh)
        /// </summary>
        public decimal? LAT { get; set; }

        /// <summary>
        /// Vị trí chấm công: Vĩ độ (Longitude) (Sử dụng trong trường hợp checkin vị trí làm việc bằng điện thoại thông minh)
        /// </summary>
        public decimal? LON { get; set; }

        /// <summary>
        /// Thông tin thêm
        /// </summary>
        public string? GhiChu { get; set; }

        public List<MODELTepDinhKem> ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
        public string? MaNV { get; set; }
        public string? HoTen { get; set; }
        public string? CaLamViec { get; set; }
    }
}
