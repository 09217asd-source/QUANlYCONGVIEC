using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests
{
    public class SaoChepChiTietTuTamUngRequest
    {
        public Guid ThanhToanTamUngId { get; set; }

        public Guid TamUngId { get; set; }
    }
}
