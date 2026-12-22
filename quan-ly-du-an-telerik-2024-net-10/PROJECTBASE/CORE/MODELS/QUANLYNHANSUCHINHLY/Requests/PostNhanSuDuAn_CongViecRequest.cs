using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.Requests
{
    public class PostNhanSuDuAn_CongViecRequest: BaseRequest
    {
        public Guid Id { get; set; }
        public double? MucCongMin { get; set; }
        public DateTime? NgayApDung { get; set; }
        public string? DinhMuc { get; set; }
        public double? DonVi { get; set; }
        public double? DonVi_GioCong { get; set; }
    }
}
