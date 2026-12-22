using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LOAITAISAN.Requests
{
    public class PostLoaiTaiSanGetListPagingRequest: GetListPagingRequest
    {
        public Guid? ChungLoaiTaiSanId { get; set; }
    }
}
