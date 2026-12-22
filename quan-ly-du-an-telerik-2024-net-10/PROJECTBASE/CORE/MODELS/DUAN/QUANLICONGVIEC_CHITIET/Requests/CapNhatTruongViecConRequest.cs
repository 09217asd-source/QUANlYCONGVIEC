namespace MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests
{
    /// <summary>
    /// 02/12/2026 — Tự lưu MỘT trường của một hoặc nhiều việc con (bảng chi tiết công việc / ngăn xem nhanh).
    /// Chỉ ghi đúng trường được gửi (khác API cap-nhat-cong-viec-con ghi đè cả bản ghi).
    /// Truong: TenCongViecCon | TrangThaiId | NgayHoanThanh (yyyy-MM-dd) | SoGioCong | Weight | Priority | BlockedFlag | IsOT | LyDoOT
    /// </summary>
    public class CapNhatTruongViecConRequest
    {
        public List<Guid> Ids { get; set; } = new();
        public string Truong { get; set; } = string.Empty;
        public string? GiaTri { get; set; }
    }

    public class CapNhatTruongViecConKetQua
    {
        public Guid Id { get; set; }
        public bool Ok { get; set; }
        public string? Loi { get; set; }
        /// <summary>Giờ công thực tế của công việc chính sau khi cập nhật (để màn hình hiện lại)</summary>
        public double? SoGioThucTeCha { get; set; }
    }
}
