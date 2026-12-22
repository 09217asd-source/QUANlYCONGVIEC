using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.PHONGBAN.Requests
{
    public class GetAllPhongBanQuanLyRequest : GetAllRequest
    {
        public Guid? DonViId { get; set; }
    }
}
