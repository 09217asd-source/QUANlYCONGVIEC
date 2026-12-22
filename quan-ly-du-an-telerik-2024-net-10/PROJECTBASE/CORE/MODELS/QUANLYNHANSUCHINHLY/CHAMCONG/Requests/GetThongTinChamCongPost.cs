using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests
{
    public class GetThongTinChamCongPost
    {
        public Guid? NhanSuId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? DuAnId { get; set; }
        public DateTime? NgayChamCong { get; set; }
        public Guid? NoiLamViecId { get; set; }
    }
}
