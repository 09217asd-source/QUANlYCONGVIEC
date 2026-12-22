namespace MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos
{
    public class MODELQuanLyDeNghiThanhToan : MODELBase
    {
        public Guid Id { get; set; }
        public string? LyDo { get; set; }
        public Double? SoTienThanhToan { get; set; }
        public string? SoTienThanhToan_Chu { get; set; }
        public bool IsDuyet { get; set; } = false;
        public DateTime? NgayDeNghi { get; set; }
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
        public string? PhongBan { get; set; }
        public string? NguoiXacNhan { get; set; }
        public bool? IsTrangThai { get; set; } = false;
        #region LOGIC MỚI
        public bool? IsNguoiNhan { get; set; } = false;
        public bool? DaGui { get; set; } = false;
        public bool? ThongBaoGui { get; set; }
        public bool? ChuaDuyet { get; set; } = false;
        public Guid? NguoiXacNhanId { get; set; }
        public bool? IsGui { get; set; } = false;
        public string? LyDoTraVe { get; set; } = "";
        public string? LyDoTraVeText { get; set; } = "";
        #endregion
        public string? NguoiYeuCau { get; set; }
        public Guid DuAnId { get; set; }
        public string? NguoiDangXuLy { get; set; }
        public string? DuAn { get; set; }
        public string? TrangThaiChi { get; set; }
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
        public int? TrangThaiChiId { get; set; } = 0;
        public string? TruongPhong_HoTen { get; set; }
        public string? TongGiamDoc_HoTen { get; set; }
        public string? KeToan_HoTen { get; set; }
    }
}
