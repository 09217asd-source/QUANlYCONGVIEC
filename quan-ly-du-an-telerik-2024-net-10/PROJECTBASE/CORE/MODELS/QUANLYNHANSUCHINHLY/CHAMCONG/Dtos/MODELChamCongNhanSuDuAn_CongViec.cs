using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos
{
    public class MODELChamCongNhanSuDuAn_CongViec: MODELBase
    {
        public Guid Id { get; set; }
        public Guid? ChamCongId { get; set; }
        public Guid? CongViecId { get; set; }
        public double? TGian { get; set; }
        public string? Loai { get; set; }
        public string? NoiDung { get; set; }
        public int? KLuong { get; set; }
        public double? OT_TGian { get; set; }
        public string? OT_Loai { get; set; }
        public string? OT_NoiDung { get; set; }
        public int? OT_KLuong { get; set; }
    }
}
