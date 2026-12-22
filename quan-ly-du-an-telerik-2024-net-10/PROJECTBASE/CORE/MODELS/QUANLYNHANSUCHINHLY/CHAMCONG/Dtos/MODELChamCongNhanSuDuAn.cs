using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos
{
    public class MODELChamCongNhanSuDuAn: MODELBase
    {
        public Guid Id { get; set; }
        public Guid? DuAnId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? NhanSuId { get; set; }
        public DateTime? NgayChamCong { get; set; }

        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public double? TongTGian { get; set; }
        public double? OT_TongTGian { get; set; }
    }
}
