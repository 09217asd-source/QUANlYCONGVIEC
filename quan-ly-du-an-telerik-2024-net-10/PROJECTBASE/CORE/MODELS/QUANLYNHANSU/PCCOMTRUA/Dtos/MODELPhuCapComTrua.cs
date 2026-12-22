using MODELS.BASE;
using System;
using System.Collections.Generic;

namespace MODELS.QUANLYNHANSU.PCCOMTRUA.Dtos
{
    public class MODELPhuCapComTrua : MODELBase
    {
        public Guid Id { get; set; }
        public DateTime NgayApDung { get; set; }
        public string MoTa { get; set; } = string.Empty;
        public List<MODELPhuCapComTruaChiTiet>? ChiTiets { get; set; }
    }
}
