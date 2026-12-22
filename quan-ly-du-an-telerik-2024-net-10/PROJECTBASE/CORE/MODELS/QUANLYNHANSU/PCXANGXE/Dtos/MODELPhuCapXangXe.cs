using MODELS.BASE;
using System;
using System.Collections.Generic;

namespace MODELS.QUANLYNHANSU.PCXANGXE.Dtos
{
    public class MODELPhuCapXangXe : MODELBase
    {
        public Guid Id { get; set; }
        public DateTime NgayApDung { get; set; }
        public string MoTa { get; set; } = string.Empty;
        public List<MODELPhuCapXangXeChiTiet>? ChiTiets { get; set; }
    }
}
