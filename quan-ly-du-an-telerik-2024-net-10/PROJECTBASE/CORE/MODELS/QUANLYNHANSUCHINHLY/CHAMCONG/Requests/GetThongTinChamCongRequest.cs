using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests
{
    public class GetThongTinChamCongRequest: GetListPagingRequest
    {
        public Guid? PhongBanId { get; set; }
        public DateTime? NgayChamCong { get; set; }
        public Guid? DuAnId { get; set; }
        public Guid? NoiLamViecId { get; set; }
        public Guid? NhanSuId { get; set; }   // 08/12: lọc tới 1 người (bấm ở cột «Nhân sự») — lọc tại FE controller
    }
}
