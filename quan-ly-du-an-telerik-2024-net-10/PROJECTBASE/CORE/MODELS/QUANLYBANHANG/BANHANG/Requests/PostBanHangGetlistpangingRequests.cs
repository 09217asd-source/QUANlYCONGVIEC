using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYBANHANG.BANHANG.Requests
{
    public class PostBanHangGetlistpangingRequests : GetListPagingRequest
    {
        public Guid? HangHoaId { get; set; }
    }
}
