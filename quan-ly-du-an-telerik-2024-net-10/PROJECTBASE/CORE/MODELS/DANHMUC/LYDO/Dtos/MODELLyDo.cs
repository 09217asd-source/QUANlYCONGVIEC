using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LYDO.Dtos
{
    public class MODELLyDo : MODELBase
    {
        public Guid Id { get; set; }

        public string Ma { get; set; } = null!;

        public string TenGoi { get; set; } = null!;
        public Guid? LoaiTaiChinhId { get; set; }
        public string TenLoaiTaiChinh { get; set; } = null!;
    }
}
