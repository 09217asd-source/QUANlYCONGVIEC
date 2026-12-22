using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYBANHANG.PHIEUNHAP.Requests
{
    public class PostPhieuNhapGetlistpagingRequests : GetListPagingRequest
    {
        public Guid? HangHoaId { get; set; }
    }
}
