using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.DANGKYLICHCONGTAC.Requests
{
    public class PostDangKyLichCongTacGetListPagingRequest : GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
        public string NguoiTao { get; set; } = null!;
    }
}
