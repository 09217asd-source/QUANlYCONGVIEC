using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.KEHOACHMAU_CHITIET.Requests
{
    public class PostKEHOACHMAU_CHITIETGetListPagingRequest : GetListPagingRequest
    {
        public Guid? Id { get; set; }
        public Guid? KeHoachMauId { get; set; }
    }
}
