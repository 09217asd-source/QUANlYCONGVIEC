using MODELS.BASE;
using System;

namespace MODELS.DUAN.KeHoachChiPhi.Requests
{
    public class GetKeHoachChiPhiByDuAnRequest : BaseRequest
    {
        public Guid DuAnId { get; set; }
        public int? PhienBan { get; set; }
    }
}
