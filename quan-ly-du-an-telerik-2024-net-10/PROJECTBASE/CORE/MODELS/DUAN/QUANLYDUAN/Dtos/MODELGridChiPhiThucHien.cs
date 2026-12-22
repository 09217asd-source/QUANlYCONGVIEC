using MODELS.DUAN.QUANLYDUAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYDUAN.Dtos
{
    public class MODELGridChiPhiThucHien
    {
        public string? GridName { get; set; } = "gridDataChiPhiThucHien";
        public int ThanhPhanId { get; set; } = 1;
        public List<PostChiPhiThucHienRequest> ListData { get; set; } = new List<PostChiPhiThucHienRequest>();

        public bool IsAllowEdit { get; set; } = true;
    }
}
