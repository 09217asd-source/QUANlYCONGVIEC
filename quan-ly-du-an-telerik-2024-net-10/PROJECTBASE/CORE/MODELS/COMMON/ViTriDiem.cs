namespace MODELS.COMMON
{
    /// <summary>
    /// 17/12/2026 — một dòng của sổ toạ độ chung dbo.HT_VITRI_MACDINH (hoặc lịch sử _LS) qua dbo.sp_VITRI_Diem.
    /// Loai: TAISAN (vị trí tài sản, cho phép chỉ có địa chỉ), KHACHHANG (vị trí chủ đầu tư / khách hàng).
    /// </summary>
    public class ViTriDiemDong
    {
        public Guid? RefId { get; set; }
        public decimal? Lat { get; set; }
        public decimal? Lon { get; set; }
        public string? DiaChi { get; set; }
        public string? GhiChu { get; set; }
        public DateTime? NgaySua { get; set; }
        public string? NguoiSua { get; set; }
        public bool? Ok { get; set; }
    }
}
