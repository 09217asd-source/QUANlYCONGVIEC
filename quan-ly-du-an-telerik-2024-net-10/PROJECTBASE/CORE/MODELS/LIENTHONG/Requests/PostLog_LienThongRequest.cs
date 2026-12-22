using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.LIENTHONG.Requests
{
    public class PostLog_LienThongRequest
    {
        public string? Ip { get; set; }

        public string? Type { get; set; }

        public string? Data { get; set; }
        public string? Message { get; set; }
    }
}
