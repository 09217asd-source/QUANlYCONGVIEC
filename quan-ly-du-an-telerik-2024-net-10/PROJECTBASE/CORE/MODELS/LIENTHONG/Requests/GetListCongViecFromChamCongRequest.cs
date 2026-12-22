using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.LIENTHONG.Requests
{
    public class GetListCongViecFromChamCongRequest : GetListPagingRequest
    {
        /// <summary>
        /// Mã nhân sự
        /// </summary>
        public string MaNhanVien { get; set; } = string.Empty;

        /// <summary>
        /// yyyyMMddHHmmss
        /// </summary>
        public string ThoiGianChamCong { get; set; } = string.Empty;
    }
}
