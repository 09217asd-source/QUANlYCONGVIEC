using System;

namespace MODELS.DUAN.ChiPhiDuAn.Requests
{
    public class GetDuAnByIdNewRequest
    {
        public Guid? Id { get; set; }

        public DateTime? TuNgay { get; set; }

        public DateTime? DenNgay { get; set; }
    }
}
