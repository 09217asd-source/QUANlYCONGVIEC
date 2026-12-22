using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests
{
    public class GetListGhiNhanChiPhiThucTeDuAnRequest: GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
    }
}
