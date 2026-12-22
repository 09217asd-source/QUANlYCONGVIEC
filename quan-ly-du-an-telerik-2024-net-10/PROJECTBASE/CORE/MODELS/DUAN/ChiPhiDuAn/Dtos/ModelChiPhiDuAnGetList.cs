using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.ChiPhiDuAn.Dtos
{
    public class ModelChiPhiDuAnGetList
    {
        public Guid? Id { get; set; }

        public string? LoaiPhieu { get; set; }

        public double? ThanhTien { get; set; }

        public DateTime? NgayTao { get; set; }

        public string? LyDo { get; set; }

        public string? NguoiDeNghi { get; set; }

        public string? PhongBan { get; set; }

    }
}
