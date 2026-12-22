using System;

namespace MODELS.QUANLYNHANSU.PAYROLL.Dtos
{
    // Nguoi ky bieu mau theo thoi diem (point-in-time): LAPBIEU | KETOAN | THUTRUONG
    public class NguoiKyModel
    {
        public Guid? Id { get; set; }
        public Guid? NhanSuId { get; set; }
        public string VaiTro { get; set; }
        public string TenVaiTro { get; set; }
        public string HoTen { get; set; }
        public string ChucDanh { get; set; }
        public DateTime? NgayHieuLuc { get; set; }
        public string GhiChu { get; set; }
        public bool IsActive { get; set; } = true;
        // tham so loc / tra cuu
        public string Keyword { get; set; }
        public string Ngay { get; set; }
    }
}
