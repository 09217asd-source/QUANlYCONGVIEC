using MODELS.BASE;
using System;

namespace MODELS.DUAN.KeHoachChiPhi.Dtos
{
    public class MODELKeHoachChiPhiGetList : MODELBase
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public string? ChuDauTu { get; set; }
        public DateTime NgayKeHoach { get; set; }
        public double? ChiPhiTrienKhai { get; set; }
        public double? PhanTramThuong { get; set; }
        public double? ChiPhiThuong { get; set; }
        public double TongChiPhiKeHoach { get; set; }
        public int SoNhomViec { get; set; }
        public int TrangThai { get; set; }
        public string? TrangThaiText { get; set; }
        public string? NguoiDuyet { get; set; }
        public DateTime? NgayDuyet { get; set; }
        public string? LyDoKhongDuyet { get; set; }
        public int PhienBan { get; set; }

        public DateTime? NgayBatDau { get; set; }
        public double? TongChiPhiThucTe { get; set; }
    }
}
