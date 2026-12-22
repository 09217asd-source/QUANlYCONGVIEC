namespace MODELS.QUANLYNHANSU.VITRIVIECLAM.Dtos
{
    // Dòng cây cơ cấu: LoaiNode = "PB" (phòng ban) | "VT" (vị trí trong phòng ban)
    public class MODELViTriViecLamTree
    {
        public string LoaiNode { get; set; } = string.Empty;
        public Guid PhongBanId { get; set; }
        public string? MaPhongBan { get; set; }
        public string? TenPhongBan { get; set; }
        public Guid? DonViId { get; set; }
        public string? TenDonVi { get; set; }
        public bool IsDonViMacDinh { get; set; }
        public int? SoLuongDinhBien { get; set; }
        public Guid? ChucVuId { get; set; }
        public string? MaChucVu { get; set; }
        public string? TenChucVu { get; set; }
        public int? CapDo { get; set; }
        public int SoNhanSu { get; set; }
    }

    public class MODELViTriViecLamNhanSu
    {
        public Guid Id { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public string? HinhAnh { get; set; }
        public Guid? PhongBanId { get; set; }
        public string? TenPhongBan { get; set; }
        public Guid? ChucVuId { get; set; }
        public string? TenChucVu { get; set; }
        public int? LoaiNhanVienId { get; set; }
        public string? TenLoaiNhanVien { get; set; }
        public bool IsActived { get; set; }
        public string? CongViecChinhDuocGiao { get; set; }
        public string? SoDienThoai { get; set; }
        public string? Email { get; set; }
        public string? SoHopDong { get; set; }
        public string? MaLoaiHopDong { get; set; }
        public string? TenLoaiHopDong { get; set; }
        public DateTime? HD_TuNgay { get; set; }
        public DateTime? HD_DenNgay { get; set; }
        public int SoDuAn { get; set; }
        public int SoDuAnChuTri { get; set; }
    }

    public class MODELViTriViecLamHopDong
    {
        public Guid Id { get; set; }
        public Guid NhanSuId { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public string? SoHopDong { get; set; }
        public string? MaLoaiHopDong { get; set; }
        public string? TenLoaiHopDong { get; set; }
        public DateTime? NgayHopDong { get; set; }
        public DateTime? HD_TuNgay { get; set; }
        public DateTime? HD_DenNgay { get; set; }
        // 0: chưa hiệu lực, 1: còn hiệu lực, 2: hết hạn, 3: hết hiệu lực (đã có HĐ mới thay thế)
        public int TinhTrang { get; set; }
        public string? SoHopDongThayThe { get; set; }
        public DateTime? NgayThayThe { get; set; }
    }

    public class MODELViTriViecLamDuAn
    {
        public Guid DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public Guid NhanSuId { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public bool IsChuTri { get; set; }
        public DateTime? ThoiGianBatDau { get; set; }
        public DateTime? ThoiGianKetThuc { get; set; }
        public string? TenTrangThai { get; set; }
    }
}
