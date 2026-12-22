using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Requests
{
    public class PostBangLuongChinhLyRequest: GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
        public Guid? NoiLamViecId { get; set; }
        public DateTime? Thang { get; set; }
        public Guid? NhanSuId { get; set; }   // 08/12: lọc tới 1 người (bấm ở cột «Nhân sự») — lọc tại FE controller, KHÔNG đổi SP lương
        public List<MODELBangLuongChinhLy> BangLuongChinhLis { get; set; } = new List<MODELBangLuongChinhLy>();
    }
}
