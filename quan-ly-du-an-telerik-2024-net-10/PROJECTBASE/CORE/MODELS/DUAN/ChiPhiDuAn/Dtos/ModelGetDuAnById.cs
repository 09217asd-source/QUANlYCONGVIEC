using MODELS.DUAN.QUANLYDUAN.Dtos;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.ChiPhiDuAn.Dtos
{
    public class ModelGetDuAnById : MODELQuanLyDuAn
    {
        public string? LoaiHopDong { get; set; }
        public string? DM_LoaiDuAn { get; set; }
        public string? TrangThai { get; set; }
        public double? ThoiGianThucHien { get; set; }
        public string? TuNgayDenNgayThucHien { get; set; }
    }
}
