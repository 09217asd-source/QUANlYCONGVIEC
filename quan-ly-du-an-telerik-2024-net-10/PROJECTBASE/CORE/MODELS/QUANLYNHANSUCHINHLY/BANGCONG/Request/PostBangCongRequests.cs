using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Request
{
    public class PostBangCongRequests: GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
        public Guid? NoiLamViecId { get; set; }
        public DateTime? Thang { get; set; }
        public Guid? NhanSuId { get; set; }
        // 09/12: lọc từ–đến bất kỳ (ưu tiên hơn Thang khi có giá trị)
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
    }
}
