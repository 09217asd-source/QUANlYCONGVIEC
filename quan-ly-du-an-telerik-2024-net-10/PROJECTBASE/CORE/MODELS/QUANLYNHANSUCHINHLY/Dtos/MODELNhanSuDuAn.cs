using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.Dtos
{
    public class MODELNhanSuDuAn: MODELBase
    {
        public Guid Id { get; set; }
        public Guid? DuAnId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? NhanSuId { get; set; }
    }
}
