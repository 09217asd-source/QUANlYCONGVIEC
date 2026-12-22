using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYCHUNGTU.Requests
{
    public class GetListQuanLyChungTuRequest : GetListPagingRequest 
    { 
        public  int ?LoaiChungTuId { get; set; }
    }
}
