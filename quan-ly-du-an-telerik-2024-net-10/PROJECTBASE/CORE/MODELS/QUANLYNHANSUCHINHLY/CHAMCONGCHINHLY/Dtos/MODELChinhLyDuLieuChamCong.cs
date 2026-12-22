namespace MODELS.QUANLYNHANSUCHINHLY.CHAMCONGCHINHLY.Dtos
{
    public class MODELChinhLyDuLieuChamCong
    {
        public Guid Id { get; set; }
        public Guid? NhanSuId { get; set; }
        public string MaNhanSu { get; set; } = string.Empty;
        public string? HoTen { get; set; }
        public string? CCCD { get; set; }
        public DateTime Ngay { get; set; }
        public DateTime? GioVao { get; set; }
        public DateTime? GioRa { get; set; }
        /// <summary>04/12: «Máy chấm công / nhập file» hoặc «Theo ca (có sản lượng: mã dự án)» — dòng theo ca do SP tự suy từ chấm công kết quả, không lưu.</summary>
        public string? Nguon { get; set; }
        /// <summary>06/12: mã dự án của lượt (nhiều dự án nối «, ») — từ nhật ký chấm nhanh/QR, ngày tự chấm, bảng công chỉnh lý.</summary>
        public string? MaDuAn { get; set; }
    }
}
