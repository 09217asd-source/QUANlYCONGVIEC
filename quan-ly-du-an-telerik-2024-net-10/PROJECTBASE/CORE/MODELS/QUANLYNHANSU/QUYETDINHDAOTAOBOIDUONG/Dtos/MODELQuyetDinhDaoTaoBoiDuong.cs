using System;
using System.Collections.Generic;

namespace MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos
{
    public class MODELQuyetDinhDaoTaoBoiDuong : MODELBase
    {
        public Guid Id { get; set; }

        public string? SoQuyetDinh { get; set; }

        public DateTime? NgayQuyetDinh { get; set; }

        public string? NoiDaoTao { get; set; }

        public double? KinhPhi { get; set; }

        public int? SoNgay { get; set; }

        public int? LoaiKhoaHocId { get; set; }
        public string? LoaiKhoaHoc { get; set; }

        public string? LopDaoTao { get; set; }

        public DateTime? TuNgay { get; set; }

        public DateTime? DenNgay { get; set; }
        public string? DanhSachNhanSu { get; set; }
        public string? HinhThuc { get; set; }
        public int? HinhThucId { get; set; }
        public string? VanBangChungChi { get; set; }

        public string? GhiChu { get; set; }
    }
}
