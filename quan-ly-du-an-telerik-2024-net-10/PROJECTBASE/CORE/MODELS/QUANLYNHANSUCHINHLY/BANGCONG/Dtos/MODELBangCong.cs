using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Dtos
{
    public class MODELBangCong: MODELBase
    {
        public Guid? DuAnId { get; set; }
        public Guid? NoiLamViecId { get; set; }
        public DateTime? NgayChamCong { get; set; }
        public Guid? NhanSuId { get; set; }
        public double? TGian { get; set; }
        public double? KLuong { get; set; }
        public string? GhiChu { get; set; }
        public double? ThanhTien { get; set; }
        public bool IsDieuChinh { get; set; } = true;
    }
}
