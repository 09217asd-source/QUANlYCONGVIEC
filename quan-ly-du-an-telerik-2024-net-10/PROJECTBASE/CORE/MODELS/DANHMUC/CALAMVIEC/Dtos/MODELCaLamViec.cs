using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.CALAMVIEC.Dtos
{
    public class MODELCaLamViec : MODELBase
    {
        public Guid Id { get; set; }
        public string TenCa { get; set; }
        public string? Ma { get; set; }

        public TimeSpan? ThoiGianBatDau { get; set; }
        public TimeSpan? ThoiGianKetThuc { get; set; }

        public string GhiChu { get; set; }
        public List<MODELTepDinhKem> ListTepDinhKem { get;set; } = new List<MODELTepDinhKem>();
       
    }
}
