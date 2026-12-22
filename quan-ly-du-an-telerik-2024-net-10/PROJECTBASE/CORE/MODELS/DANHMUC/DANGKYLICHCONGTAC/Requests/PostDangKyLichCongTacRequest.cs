using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.DANGKYLICHCONGTAC.Requests
{
    public class PostDangKyLichCongTacRequest : BaseRequest
    {
        public Guid? Id { get; set; }

        public Guid? DuAnId { get; set; }
        public DateTime? ThoiGianDi { get; set; }
        public string TenDuAn { get; set; }
        public DateTime? ThoiGianVe { get; set; }
    }
}
