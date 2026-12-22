using MODELS.BASE;
using System;

namespace MODELS.DANHMUC.HINHTHUCDAOTAO.Dtos
{
    public class MODELHinhThucDaoTao : MODELBase
    {
        public Guid Id { get; set; }
        public string? Ma { get; set; }
        public string TenGoi { get; set; } = string.Empty;
        public string? GhiChu { get; set; }
    }
}
