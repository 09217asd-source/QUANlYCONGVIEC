using MODELS.BASE;
using System.Collections.Generic;

namespace MODELS.DUAN.ChiPhiDuAn.Dtos
{
    public class GetListTuChiResponse : GetListPagingResponse
    {
        public string? TongTien { get; set; } = "0";
    }
}
