using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.NOIDUNGYEUCAU.Requests
{
    public class GetAllPhanHeForAutoCompleteRequest : GetAllRequest
    {
        public Guid? DuAnId { get; set; }
    }
}
