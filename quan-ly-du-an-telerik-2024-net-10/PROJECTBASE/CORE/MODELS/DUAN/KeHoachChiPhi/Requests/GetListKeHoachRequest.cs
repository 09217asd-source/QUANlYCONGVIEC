using MODELS.BASE;
using System;

namespace MODELS.DUAN.KeHoachChiPhi.Requests
{
    public class GetListKeHoachRequest : GetListPagingRequest
    {
        public int? TrangThaiId { get; set; }
    }
}
