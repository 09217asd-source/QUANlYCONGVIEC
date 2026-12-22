using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.CONGVIEC.Dtos
{
    public class MODELCongViec: MODELBase
    {
        public Guid Id { get; set; }
        public string? Ma { get; set; }
        public string? TenGoi { get; set; }
        public string? DinhMuc { get; set; }
        [UIHint("Double")]
        public int? DonVi { get; set; }
        public double? MucCongMin { get; set; }
        public double? MucCongMinCN { get; set; }
        public string? YeuCauSp { get; set; }
        public double? DinhMucSaiSot { get; set; }
        public double? Theo01h { get; set; }
        [UIHint("Double")]
        public double? DonVi_GioCong { get; set; } = 8;

        public DateTime? NgayApDung { get; set; }
        /// <summary>
        /// 1: Theo ngày 2: sản lượng
        /// </summary>
        public int? LoaiChamCongId { get; set; }
    }
}
