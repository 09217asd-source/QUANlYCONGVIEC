using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests
{
    public class GetListTestLoiThongKeRequest : GetListPagingRequest
    {
        public Guid? CongViecId { get; set; }
        public Guid? TaiKhoanId { get; set; }
        public string? UserName { get; set; }
    }
}
