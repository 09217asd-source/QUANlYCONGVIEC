using MODELS.BASE;
using System;
using System.Collections.Generic;

namespace MODELS.DUAN.KeHoachChiPhi.Requests
{
    public class PostGuiDuyetKeHoachChiPhiRequest : BaseRequest
    {
        public List<Guid> Ids { get; set; } = new();
    }
}
