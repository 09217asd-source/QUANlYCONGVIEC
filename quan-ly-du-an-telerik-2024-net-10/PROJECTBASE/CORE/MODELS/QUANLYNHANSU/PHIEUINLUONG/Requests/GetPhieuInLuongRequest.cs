using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSU.PHIEUINLUONG.Requests
{
    public class GetPhieuInLuongRequest
    {
        public Guid NhanSuId { get; set; }

        public DateTime ThangNam { get; set; }
    }
}
