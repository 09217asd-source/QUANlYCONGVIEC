using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PCCOMTRUA.Dtos
{
    public class MODELPhuCapComTruaChiTiet : MODELBase
    {
        public Guid Id { get; set; }
        public Guid PhuCapId { get; set; }

        [UIHint("ClientThamNien")]
        public int Nam { get; set; }

        [UIHint("ClientPhuCap")]
        public int PhuCap { get; set; }
    }
}
