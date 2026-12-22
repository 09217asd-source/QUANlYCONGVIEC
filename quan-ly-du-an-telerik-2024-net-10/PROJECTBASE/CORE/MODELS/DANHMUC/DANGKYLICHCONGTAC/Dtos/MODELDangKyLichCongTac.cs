using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.DANGKYLICHCONGTAC.Dtos
{
    public class MODELDangKyLichCongTac :  MODELBase
    {
        public Guid Id { get; set; }
        public Guid PhuongTienId { get; set; }
        public Guid DuAnId { get; set; }
        public string TenDuAn { get; set; }
        public string? DiaDiem { get; set; }
        public DateTime? ThoiGianDi { get; set; }

        public DateTime? ThoiGianVe { get; set; }
    }
}
