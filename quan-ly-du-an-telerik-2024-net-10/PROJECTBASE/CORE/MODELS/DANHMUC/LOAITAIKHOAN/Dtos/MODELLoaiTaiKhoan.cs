using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LOAITAIKHOAN.Dtos
{
    public class MODELLoaiTaiKhoan : MODELBase
    {
        public Guid Id { get; set; }

        public string? Ma { get; set; }

        public string TenGoi { get; set; } = null!;
    }
}
