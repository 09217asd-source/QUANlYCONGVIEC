using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PCKHAC.Dtos
{
    public class MODELPhuCapKhacChiTiet : MODELBase
    {
        public Guid Id { get; set; }
        public Guid PhuCapKhacId { get; set; }
        public Guid NhanSuId { get; set; }

        [UIHint("ClientNhanSu")]
        public MODELCombobox? ClientNhanSu { get; set; } = new MODELCombobox();

        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public string? TenChucDanh { get; set; }
        public string? TenPhongBan { get; set; }
        public double SoTien { get; set; }
        public bool IsThue { get; set; }
        public double? PhanTramThue { get; set; }
        public double? TienThue { get; set; }
        public double ThanhTienSauThue { get; set; }
        public string? GhiChu { get; set; }
        public string? ChiTietGhiChu { get; set; }
    }
}
