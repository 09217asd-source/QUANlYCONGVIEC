using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYTAMUNG.Dtos
{
    public class ModelQuanLyTamUng_HoanUng
    {
        public Guid Id { get; set; }

        public DateTime? NgayTao { get; set; }

        public string? LyDo { get; set; }

        public string? DuAn { get; set; }

        public string? PhongBan { get; set; }

        public double? SoTienTamUng { get; set; }

        public string? TrangThai { get; set; }
    }
}
