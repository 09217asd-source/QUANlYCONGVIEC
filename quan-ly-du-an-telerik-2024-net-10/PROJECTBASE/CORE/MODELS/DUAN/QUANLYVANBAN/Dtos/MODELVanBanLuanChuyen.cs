using System;

namespace MODELS.DUAN.QUANLYVANBAN.Dtos
{
    /// <summary>Một bước luân chuyển/xử lý văn bản (chuyển từ người gửi đến người nhận).</summary>
    public class MODELVanBanLuanChuyen
    {
        public Guid Id { get; set; }
        public Guid VanBanId { get; set; }
        public Guid? NguoiGuiId { get; set; }
        public Guid? NguoiNhanId { get; set; }
        public string? NoiDungChuyen { get; set; }
        /// <summary>0 Chờ nhận, 1 Đã nhận, 2 Đã xử lý</summary>
        public int TrangThai { get; set; }
        public string? YKienXuLy { get; set; }
        public int ThuTu { get; set; }
        public DateTime? NgayChuyen { get; set; }
        public DateTime? NgayNhan { get; set; }
        public DateTime? NgayXuLy { get; set; }
        public string? TenNguoiGui { get; set; }
        public string? TenNguoiNhan { get; set; }
        public string? TenTrangThai { get; set; }
    }
}
