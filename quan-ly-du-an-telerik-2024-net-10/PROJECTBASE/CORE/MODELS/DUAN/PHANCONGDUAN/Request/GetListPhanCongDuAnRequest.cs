using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.PHANCONGDUAN.Request
{
    public class GetListPhanCongDuAnRequest : GetListPagingRequest
    {
        public Guid? GiaiDoanId { get; set; }

        public Guid? NguoiChuTriId { get; set; }

        public Guid? TinhThanhId { get; set; }

        public int? TrangThaiId { get; set; }

        public Guid? ChuDauTuId { get; set; }

        public Guid? LoaiDuAnId { get; set; }
    }
}
