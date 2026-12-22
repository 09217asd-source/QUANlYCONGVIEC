namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostThongTinNhanSuGetListPagingRequest : GetListPagingRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public int? QuocTichId { get; set; }
        public Guid? DanTocId { get; set; }
        public Guid? TonGiaoId { get; set; }
        public int? TrinhDoHocVanId { get; set; }
        public DateTime? TuNgayKyHD { get; set; }
        public DateTime? DenNgayKyHD { get; set; }
        public int? LoaiNhanVienId { get; set; }
        /// <summary>CSV nhiều loại nhân viên để lọc theo nhóm đối tượng trả lương (vd "1,2" = nhóm Lương cơ bản).</summary>
        public string? LoaiNhanVienIds { get; set; }
        public int? TrangThaiLamViec { get; set; }
        public int? TrangThaiTraLuong { get; set; }
        /// <summary>04/12/2026: người KHÔNG thuộc phòng ban — "THOIVU" (đang làm) | "NGHI" (đã nghỉ) | "ALL"; null = không lọc.</summary>
        public string? NhomKhongPB { get; set; }
        /// <summary>04/12/2026: lọc theo dự án hiển thị (fn_HR_NhanSu_DuAnHienThi); Guid.Empty = chưa gắn dự án.</summary>
        public Guid? DuAnId { get; set; }
    }
}
