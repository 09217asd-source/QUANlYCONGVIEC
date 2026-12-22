namespace MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos
{
    public class MODELQuanLyThanhToanTamUng : MODELBase
    {
        public Guid Id { get; set; }
        public string? LyDo { get; set; }
        public Double? SoTienTamUng { get; set; }
        public string? SoTienTamUng_Chu { get; set; }
        public List<Guid>? ThanhPhanDiCongTacIds { get; set; }
        public string? ThanhPhanDiCongTac { get; set; }
        public string? NguoiYeuCau { get; set; }
        public bool IsDuyet { get; set; } = false;
        public DateTime? NgayTamUng { get; set; }
        public string? GhiChu { get; set; }
        public Guid? TongGiamDocId { get; set; }
        public Guid? TruongPhongId { get; set; }
        public Guid? NguoiDuyetId { get; set; }
        public string? BoPhan { get; set; }
        public int? ChucVuNguoiDuyet { get; set; }
        public bool? checkTongGiamDocDuyet { get; set; }
        public bool? checkTruongPhongDuyet { get; set; }
        public bool? checkKeToanDuyet { get; set; }
        public string? NguoiDeNghi { get; set; }
        public double? SoTienThanhToanTamUng { get; set; }
        public string? PhongBan { get; set; }
        #region LOGIC MỚI
        public bool IsTrangThai { get; set; } = false;
        public string? NguoiXacNhan { get; set; }
        public Guid? NguoiXacNhanId { get; set; }
        public string? nguoinhantext { get; set; }
        public string? NgayTaoTest { get; set; }
        public DateTime? NgayTao { get; set; }
        #endregion
        public Guid DuAnId { get; set; }
        public string? NguoiDangXuLy { get; set; }
        public string? DuAn { get; set; }
        public string? TrangThaiThuHoi { get; set; }
        public string? TrangThaiDuyet { get; set; }
        public string? TrangThaiDuyetColor { get; set; }
        public int ProgressStatus
        {
            get
            {
                var progress = 0;
                if (checkTruongPhongDuyet == true) progress++;
                if (checkTongGiamDocDuyet == true) progress++;
                if (checkKeToanDuyet == true) progress++;
                return progress;
            }
        }

        public int? TrangThaiThuHoiId { get; set; }
        public string? TruongPhong_HoTen { get; set; }
        public string? TongGiamDoc_HoTen { get; set; }
        public string? KeToan_HoTen { get; set; }
    }
}
