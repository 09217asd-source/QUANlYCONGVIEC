using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.TAICHINH.QUANLYCHI.Requests
{
    public class PostQuanLyChiChiTietGetListRequest : GetListPagingRequest
    {
        public Guid PhieuChiId { get; set; }
    }
}