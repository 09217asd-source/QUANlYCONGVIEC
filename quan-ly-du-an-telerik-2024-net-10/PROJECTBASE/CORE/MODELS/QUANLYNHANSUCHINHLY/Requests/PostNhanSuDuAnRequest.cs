using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.Requests
{
    public class PostNhanSuDuAnRequest: BaseRequest
    {
        public Guid? DuAnId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? NhanSuId { get; set; }
        public double? HeSoOT { get; set; }   // 04/12/2026: quy tắc sổ SHSL
        public double? HeSoCN { get; set; }
    }
}
