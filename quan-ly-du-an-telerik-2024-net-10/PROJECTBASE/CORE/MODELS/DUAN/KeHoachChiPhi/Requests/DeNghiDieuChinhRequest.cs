using MODELS.BASE;
using System;

namespace MODELS.DUAN.KeHoachChiPhi.Requests
{
    public class DeNghiDieuChinhRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public string? LyDoDieuChinh { get; set; }
    }
}
