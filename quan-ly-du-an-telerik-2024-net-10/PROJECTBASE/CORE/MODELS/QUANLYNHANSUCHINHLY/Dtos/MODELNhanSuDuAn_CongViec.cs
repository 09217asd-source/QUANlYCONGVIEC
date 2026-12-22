using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.Dtos
{
    public class MODELNhanSuDuAn_CongViec
    {
        public Guid Id { get; set; }
        public Guid? NhanSuChinhLyId { get; set; }
        public Guid? CongViecId { get; set; }
        public double? MucCongMin { get; set; }
        public DateTime? NgayApDung { get; set; }
        public string? MaCongViec { get; set; }
        public string? TenCongViec { get; set; }
        public string? DinhMuc { get; set; }
        public double? DonVi { get; set; }
        public double? DonVi_GioCong { get; set; }
    }
}
