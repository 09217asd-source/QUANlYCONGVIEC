using MODELS.DUAN.HOSODUAN.Dtos;

namespace MODELS.DUAN.CAYHOSODUAN.Dtos
{
    public class MODELCayHoSoDuAn_TaiLieu : MODELHoSoDuAn_TepDinhKem
    {
        public string? LoaiHoSo { get; set; }
    }

    /// <summary>Một tệp thuộc dự án, gom từ mọi chức năng có đính kèm.</summary>
    public class MODELCayHoSoDuAn_Tep
    {
        public Guid Id { get; set; }
        /// <summary>HOSO | CONGVIEC | KIEMTHU | YEUCAU | VANBAN | YKIEN | CHIPHI | CHI | THU</summary>
        public string Nguon { get; set; } = string.Empty;
        public string TenNguon { get; set; } = string.Empty;
        /// <summary>Nơi đính kèm: tên việc, số văn bản, số phiếu…</summary>
        public string? NoiDinhKem { get; set; }
        public string? TenFile { get; set; }
        public string? TenMoRong { get; set; }
        public double DoLon { get; set; }
        public string? Url { get; set; }
        public string? GhiChu { get; set; }
        public DateTime? Ngay { get; set; }
        public string? Nguoi { get; set; }
        public bool DuocXoa { get; set; }
    }
}
