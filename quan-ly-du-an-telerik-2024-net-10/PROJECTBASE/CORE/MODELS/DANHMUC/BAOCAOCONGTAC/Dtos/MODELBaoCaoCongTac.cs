using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.BAOCAOCONGTAC.Dtos
{
    public class MODELBaoCaoCongTac : MODELBase
    {
        public Guid Id { get; set; }

        public Guid LienKetId { get; set; }

        public DateTime ThoiGian { get; set; }

        public string NoiDung { get; set; } = null!;

        public string? GhiChu { get; set; }
    }
}
