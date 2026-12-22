using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYVANBAN.Requests
{
    public class PostQuanLyVanBanGetlistPagingRequests : GetListPagingRequest
    {
        public Guid? LoaiVanBanId { get; set; }
        public Guid? DuAnId { get; set; }
    }
}
