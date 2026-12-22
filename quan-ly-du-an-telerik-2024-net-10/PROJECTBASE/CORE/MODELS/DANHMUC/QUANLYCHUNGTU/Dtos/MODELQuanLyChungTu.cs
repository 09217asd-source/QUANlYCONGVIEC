using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYCHUNGTU.Dtos
{
     public class MODELQuanLyChungTu : MODELBase
       {
        public Guid Id { get; set; }
        public string? SoChungTu { get; set; }

        public DateTime? NgayChungTu { get; set; }

        public string? TenNguoiMuaBan { get; set; }

        public double? SoTienTruocThue { get; set; }

        public double? SoTienThue { get; set; }

        public double? TongSoTienSauThue { get; set; }

        public string? ThongTinNguoiGiaoDich { get; set; }

        public double? SoTien { get; set; }

        public string? ChungTuKemTheo { get; set; }

        public string? TenTaiSan { get; set; }

        public string? LyDo { get; set; }

        public string? DonViTinh { get; set; }

        public double? DonGia { get; set; }

        public int? SoLuong { get; set; }

        public double? TongSoTien { get; set; }

        public int LoaiChungTuId { get; set; }
        public string? NoiDung { get; set; }

        public string? LoaiChungTu { get; set; }
        public List<MODELTepDinhKem> ListTepDinhKemChungTu { get; set; }
    }
}
