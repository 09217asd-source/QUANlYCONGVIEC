using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PCXANGXE.Dtos
{
    public class MODELPhuCapXangXeChiTiet : MODELBase
    {
        public Guid Id { get; set; }
        public Guid PhuCapId { get; set; }

        public string ChucDanhId { get; set; } = string.Empty;

        [UIHint("ClientChucDanhMultiSelect")]
        public List<string> ChucDanhIds { get; set; } = new List<string>();

        public string? TenChucDanh { get; set; }

        [UIHint("ClientPhuCap")]
        public int PhuCap { get; set; }
    }
}
