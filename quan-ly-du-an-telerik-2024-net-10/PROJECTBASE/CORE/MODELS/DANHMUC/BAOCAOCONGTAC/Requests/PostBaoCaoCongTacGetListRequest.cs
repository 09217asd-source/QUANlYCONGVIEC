using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.BAOCAOCONGTAC.Requests
{
    public class PostBaoCaoCongTacGetListRequest : GetListPagingRequest
    {
        public Guid? LienKetId { get; set; }
    }
}
