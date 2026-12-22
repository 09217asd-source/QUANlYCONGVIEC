using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.PHUCAP.Requests
{
    public class PostThongTinNhanSu_PhuCapRequest: BaseRequest
    {
        public Guid Id { get; set; }
        public Guid? NhanSuId { get; set; }
        public string? TenPhuCap { get; set; }
        public double? SoTien { get; set; }
    }
}
