using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Requests
{
    public class GetListThongKeSoGioCongTheoDuAnRequest : GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
    }
}
