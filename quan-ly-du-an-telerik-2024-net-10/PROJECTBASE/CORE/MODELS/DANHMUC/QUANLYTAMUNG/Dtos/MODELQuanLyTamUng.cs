using MODELS.BASE;

namespace MODELS.DANHMUC.QUANLYTAMUNG.Dtos
{
    public class MODELQuanLyTamUng : MODELBase
    {
        public Guid Id { get; set; }
        public string? LyDo { get; set; }
        public Double? SoTienTamUng { get; set; }
        public string? SoTamUng { get; set; }
        public string? SoTienTamUng_Chu { get; set; }
        public List<Guid>? ThanhPhanDiCongTacIds { get; set; }
        public string? ThanhPhanDiCongTac { get; set; }
        public string? NguoiYeuCau { get; set; }
        public bool IsDuyet { get; set; } = false;
        public DateTime? NgayTamUng { get; set; }
        public string? GhiChu { get; set; }
        public Guid? TongGiamDocId { get; set; }
        public Guid? TruongPhongId { get; set; }
        public Guid? KeToanId { get; set; }
        public Guid? NguoiDuyetId { get; set; }
        public string? BoPhan { get; set; }
        public int? ChucVuNguoiDuyet { get; set; }
        public bool? checkTongGiamDocDuyet { get; set; }
        public bool? checkTruongPhongDuyet { get; set; }
        public bool? checkKeToanDuyet { get; set; }
        public bool? IsTaiKhoanKeToan { get; set; } = false;
        public string? PhongBan { get; set; }
        #region LOGIC MỚI
        public bool IsTrangThai { get; set; } = false;
        public string? NguoiXacNhan { get; set; }
        public Guid? NguoiXacNhanId { get; set; }
        public string? nguoinhantext { get; set; }
        #endregion
        public string? NguoiDangXuLy { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? NguoiYeuCauId { get; set; }
        public string? LyDoTraVeText { get; set; } = "";
        public int TrangThaiChiId { get; set; } = 0;
        public bool IsView { get; set; } = true;
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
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

        public string? TruongPhong_HoTen { get; set; }
        public string? TongGiamDoc_HoTen { get; set; }
        public string? KeToan_HoTen { get; set; }
        public bool IsTamUngLuong { get; set; } = false;

    }
}
