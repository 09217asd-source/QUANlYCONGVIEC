using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.QUANLICONGVIEC.Requests
{
     public class PostThongKeCongViecRequest: GetListPagingRequest
        { 
            public Guid? TaiKhoanId { get; set; }
            public Guid? DuAnId { get; set; }
            public Guid? PhongBanId { get; set; }
            public Guid? ChiTietCongViecId { get; set; }
            
        }
}
