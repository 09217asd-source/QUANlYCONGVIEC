using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYDUAN_PHANCONGNHANSU.Dtos
{
    public class MODELPhanCongNhanSu : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public Guid NhanSuId { get; set; }
    }
}
