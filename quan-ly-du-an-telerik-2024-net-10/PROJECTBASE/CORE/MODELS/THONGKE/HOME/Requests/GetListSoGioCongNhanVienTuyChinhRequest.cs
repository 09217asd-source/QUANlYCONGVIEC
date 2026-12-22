using MODELS.COMMON;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.HOME.Requests
{
    public class GetListGioCongNhanVienTuyChinhRequest : GetListPagingRequest
    {
        public Guid? DonViId { get; set; } = CommonConst._donViHINOVA;

        public Guid? PhongBanId { get; set; }

        public bool HasTruongPhong = false;
    }
}
