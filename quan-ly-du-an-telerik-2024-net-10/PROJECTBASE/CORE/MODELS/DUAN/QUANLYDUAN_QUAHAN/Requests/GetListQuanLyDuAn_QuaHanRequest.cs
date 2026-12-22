using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYDUAN_QUAHAN.Requests
{
   public class GetListQuanLyDuAn_QuaHanRequest : GetListPagingRequest
    {
        public Guid? KeHoachMauId { get; set; }
        public Guid? GiaiDoanId { get; set; }
        public int? LoaiDuAn { get; set; }
    }
}
