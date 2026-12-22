using MODELS.BASE;
using System;

namespace MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos
{
    public class MODELNhanSuForKhenThuongKyLuat : MODELBase
    {
        public Guid Id { get; set; }
        public string? MaNhanSu { get; set; }
        public string? CCCD { get; set; }
        public string? HoTen { get; set; }
        public DateTime? NgaySinh { get; set; }
        public string? LoaiHopDongStr { get; set; }
        public string? ChucDanhStr { get; set; }
        public string? GioiTinhStr { get; set; }
        public string? DonViStr { get; set; }
        public string? PhongBanStr { get; set; }
        public string? NoiSinh { get; set; }
        public string? SoDienThoai { get; set; }
        public Guid? NhanSuId { get; set; }
    }
}
