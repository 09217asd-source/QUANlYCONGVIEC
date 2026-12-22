using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.ChiPhiDuAn.Dtos
{
    public class GetListChiPhiDuAnResponse : GetListPagingResponse
    {
        public string? TongTienThanhToan { get; set; } = "0";

        public int? TongSoPhieu { get; set; }
    }
}
