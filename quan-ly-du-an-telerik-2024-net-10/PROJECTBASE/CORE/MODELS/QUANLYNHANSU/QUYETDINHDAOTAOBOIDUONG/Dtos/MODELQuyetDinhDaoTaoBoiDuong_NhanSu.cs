using System;

namespace MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos
{
    public class MODELQuyetDinhDaoTaoBoiDuong_NhanSu : MODELBase
    {
        public Guid Id { get; set; }
        public Guid QuyetDinhId { get; set; }
        public Guid NhanSuId { get; set; }
        public string? SoQuyetDinh { get; set; }
        public DateTime? NgayQuyetDinh { get; set; }
        public string? NoiDaoTao { get; set; }

        public double? KinhPhi { get; set; }

        public int? SoNgay { get; set; }

        public int? LoaiKhoaHocId { get; set; }
        public string? LoaiKhoaHocStr { get; set; }

        public string? LopDaoTao { get; set; }
        public string? HinhThuc { get; set; }
        public int? HinhThucId { get; set; }
        public string? VanBangChungChi { get; set; }

        public DateTime? TuNgay { get; set; }

        public DateTime? DenNgay { get; set; }
        public string? GhiChu { get; set; }
    }
}
