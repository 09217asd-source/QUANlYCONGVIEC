using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LOAITAISAN.Dtos
{
    public class MODELLoaiTaiSan: MODELBase
    {
        public Guid Id { get; set; }

        public string Ma { get; set; } = null!;

        public string TenGoi { get; set; } = null!;

        public Guid? ChungLoaiTaiSanId { get; set; }

        public string? ChungLoaiTaiSan { get; set; }

        public string? MoTa { get; set; }
    }
}
