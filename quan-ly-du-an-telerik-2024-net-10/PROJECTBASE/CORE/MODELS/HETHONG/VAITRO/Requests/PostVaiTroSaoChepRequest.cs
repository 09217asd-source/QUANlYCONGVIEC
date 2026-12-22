using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.HETHONG.VAITRO.Requests
{
    public class PostVaiTroSaoChepRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public string? TenGoi { get; set; }
    }
}
