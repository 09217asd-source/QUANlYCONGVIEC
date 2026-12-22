using FluentValidation;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.PHUCAP.Requests;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    #region

    public class PostSalaryScaleVtvlRequest
    {
        public Guid? Id { get; set; }

        public string MaVTVL { get; set; }

        public string TenVTVL { get; set; }

        public decimal Bac1 { get; set; }

        public decimal MucTangMoiBac { get; set; }

        public int SoBacLuong { get; set; }

        public int ThuTu { get; set; }

        public string GhiChu { get; set; }

        /// <summary>
        /// Danh sách chức vụ được gắn với vị trí việc làm.
        /// </summary>
        public List<Guid> ChucVuIds { get; set; } = new List<Guid>();
    }
    public class PostSalaryScaleRequest
    {
        public DateTime? NgayApDung { get; set; }

        public Guid? MucLuongCoSoId { get; set; }

        public int? Nam { get; set; }
    }
    #endregion
    #region
    public class PostLuongCaNhanGetListPagingRequest
    {
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? ChinhSachNgayCongId { get; set; }
        public string Keyword { get; set; }

        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }
    #endregion

    #region Luong co ban
    public class PostCauHinhLuongNhanSuGetListRequest
    {
        public string Keyword { get; set; }

        public Guid? PhongBanId { get; set; }

        public int PageIndex { get; set; } = 1;

        public int RowPerPage { get; set; } = 20;
    }


    public class PostCauHinhLuongNhanSuUpdateRequest
    {
        public Guid NhanSuId { get; set; }
        public int LoaiNhanVienId { get; set; }
        public int? BacLuong { get; set; }
        public decimal? HeSoLuong { get; set; }
        public decimal? MucLuongCoSo { get; set; }
        public decimal? MucLuong { get; set; }
        public bool? IsChamCong { get; set; }
    }
    #endregion

    #region Tang ca
    public class PostTangCaGetListPagingRequest
    {
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? ChinhSachNgayCongId { get; set; }
        public string Keyword { get; set; }

        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }
    #endregion


    #region Tam ung
    public class PostChiTamUngGetListRequest
    {
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public int? LoaiNhanVienId { get; set; }
        public string Keyword { get; set; }

        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }

    public class PostChiTamUngSaveRequest
    {
        public Guid? Id { get; set; }
        public Guid NhanSuId { get; set; }

        public int Nam { get; set; }
        public int Thang { get; set; }

        public DateTime? NgayChi { get; set; }

        public string SoTaiKhoan { get; set; }
        public string TenDonViThuHuong { get; set; }
        public string NganHangThuHuong { get; set; }

        public decimal SoTien { get; set; }
        public string ChiTietThanhToan { get; set; }
        public string GhiChu { get; set; }
    }
    #endregion
    #region luong khoan
    public class PostKhoanNgayNghiTangThemRequest
    {
        public Guid? Id { get; set; }
        public Guid NhanSuId { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }
        public decimal SoTien { get; set; }
        public string GhiChu { get; set; }

    }
    public class PostKhoanNgayNghiTangThemGetListRequest
    {
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public string Keyword { get; set; }
        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }

    public class PostTinhLuongKhoanThangRequest
    {
        public int Nam { get; set; }
        public int Thang { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? ChinhSachNgayCongId { get; set; }
        public string Keyword { get; set; }
        public bool GhiDe { get; set; }
    }

    public class PostLuongKhoanSaveRequest
    {
        public Guid Id { get; set; }
        public Guid NhanSuId { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }
        public int LoaiNhanVienId { get; set; }

        public decimal? MucTienCongKhoan { get; set; }
        public decimal? SoNgayCong { get; set; }
        public decimal NgayNghiTangThem { get; set; }
        public string GhiChu { get; set; }
    }
    #endregion

    #region Ngay lam viec
    public class PostNhanSuNgayLamViecGetListRequest
    {
        public int? Nam { get; set; }

        public int? Thang { get; set; }

        public Guid? PhongBanId { get; set; }

        public string? Keyword { get; set; }

        public int PageIndex { get; set; } = 1;

        public int RowPerPage { get; set; } = 20;
    }
    public class PostGenerateNhanSuNgayLamViecRequest
    {
        public Guid? NhanSuId { get; set; }

        public int Nam { get; set; }

        public int Thang { get; set; }
    }
    public class PostUpdateNhanSuNgayLamViecRequest
    {
        public Guid Id { get; set; }

        public decimal? SoNgayDieuChinh { get; set; }

        public string? LyDoDieuChinh { get; set; }

        public string? GhiChu { get; set; }
    }
    public class PostMoKhoaNhanSuNgayLamViecRequest
    {
        public Guid Id { get; set; }

        public string? LyDoMoKhoa { get; set; }
    }
    public class PostThangCongGetListPagingRequest
    {
        public int? Nam { get; set; }

        public Guid? ChinhSachNgayCongId { get; set; }

        public string? Keyword { get; set; }

        public int PageIndex { get; set; } = 1;

        public int RowPerPage { get; set; } = 20;
        public int? Thang { get; set; }
    }
    public class PostGenerateThangCongRequest
    {
        public int TuNam { get; set; } = 2020;

        public int DenNam { get; set; } = 2029;

        public Guid? ChinhSachNgayCongId { get; set; }
    }
    public class PostThangCongDetailRequest
    {
        public int Nam { get; set; }

        public int Thang { get; set; }

        public Guid ChinhSachNgayCongId { get; set; }
    }
    public class PostLockThangCongRequest
    {
        public Guid Id { get; set; }

        public bool IsKhoa { get; set; }
    }
    public class PostNgayNghiLeGetListPagingRequest
    {
        public int? Nam { get; set; }

        public int? LoaiNgay { get; set; }

        public string? Keyword { get; set; }

        public int PageIndex { get; set; } = 1;

        public int RowPerPage { get; set; } = 20;
    }
    public class PostNgayNghiLeRequest
    {
        public Guid? Id { get; set; }

        public DateTime Ngay { get; set; }

        public string? TenNgay { get; set; }

        public int LoaiNgay { get; set; }

        public string? GhiChu { get; set; }
    }
    #endregion

    #region Luong
    public class PayrollCalculateRequest
    {
        public Guid? NhanSuId { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }
    }
    public class PostLuongKhoanGetListPagingRequest
    {
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public Guid? PhongBanId { get; set; }
        public string Keyword { get; set; }

        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }
    public class PostPayrollGetListPagingRequest : GetListPagingRequest
    {
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public Guid? PhongBanId { get; set; }
        public string? Keyword { get; set; }

    }
    #endregion

    #region Bao hiem
    public class PostInsuranceConfigRequest
    {
        public Guid? Id { get; set; }

        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }

        public decimal TyLeBhxhNld { get; set; } = 8;
        public decimal TyLeBhxhDv { get; set; } = 17.5M;

        public decimal TyLeBhytNld { get; set; } = 1.5M;
        public decimal TyLeBhytDv { get; set; } = 3;

        public decimal TyLeBhtnNld { get; set; } = 1;
        public decimal TyLeBhtnDv { get; set; } = 1;

        public decimal? TyLeKpcdDv { get; set; } = 2;
        public decimal TyLeBhKhauTru { get; set; } = 10.5M;
        public string GhiChu { get; set; }
        public bool IsActived { get; set; } = true;
    }
    public class PostInsuranceConfigGetListPagingRequest
    {
        public string Keyword { get; set; }
        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }
    #endregion
    #region Doc hai
    public class PostPCDocHaiRequest
    {
        public Guid? Id { get; set; }

        public string? TenPhuCap { get; set; }

        public decimal SoTien { get; set; }

        public decimal? TyLe { get; set; }

        public int DonViTinh { get; set; } = 2;

        public bool IsTinhTheoNgayCong { get; set; } = true;

        public string? GhiChu { get; set; }

        public int? ThuTu { get; set; }

        public bool IsActived { get; set; } = true;
        public string? TenGoi { get; set; }
        public DateTime? NgayApDung { get; set; }
    }

    public class PostDocHaiGetListPagingRequest
    {
        public string Keyword { get; set; }
        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }
    #endregion

    #region Com
    public class PostPCComTruaRequest
    {
        public Guid? Id { get; set; }

        public int? TuThang { get; set; }
        public int? DenThang { get; set; }

        public decimal SoTien { get; set; }

        public bool IsTinhTheoNgayCong { get; set; } = true;

        public string GhiChu { get; set; }

        public int? ThuTu { get; set; }

        public bool IsActived { get; set; } = true;
    }
    public class PostComTruaGetListPagingRequest
    {

        public string Keyword { get; set; }
        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }
    #endregion
    public class PostPayrollAllowanceRequest : BaseRequest
    {
        public Guid? Id { get; set; }

        public string? MaPhuCap { get; set; }
        public string TenPhuCap { get; set; } = string.Empty;
        public int LoaiPhuCap { get; set; } = 1;
        public string? GhiChu { get; set; }
        public int? ThuTu { get; set; }
        public new bool IsActived { get; set; } = true;

        // =========================
        // Định mức phụ cấp
        // =========================
        public Guid? RateId { get; set; }
        public Guid? PhuCapId { get; set; }

        public int KieuTinh { get; set; } = 1;
        public int? TuThang { get; set; }
        public int? DenThang { get; set; }

        public Guid? ChucVuId { get; set; }

        public int DonViTinh { get; set; } = 1;

        public decimal? SoTien { get; set; }
        public decimal? TyLe { get; set; }

        public bool IsTinhTheoNgayCong { get; set; } = true;

        public string? RateGhiChu { get; set; }
        public int? RateThuTu { get; set; }
        public bool RateIsActived { get; set; } = true;
    }
    public class PostPayrollAllowanceGetListPagingRequest : GetListPagingRequest
    {
        public int? LoaiPhuCap { get; set; }
        public string? Keyword { get; set; }
    }
    public class PostPayrollAllowanceRateRequest
    {
        public Guid? Id { get; set; }
        public Guid PhuCapId { get; set; }

        public int KieuTinh { get; set; }

        public int? TuThang { get; set; }
        public int? DenThang { get; set; }

        public Guid? ChucVuId { get; set; }

        public int DonViTinh { get; set; }

        public decimal SoTien { get; set; }
        public decimal? TyLe { get; set; }

        public bool IsTinhTheoNgayCong { get; set; } = true;

        public string GhiChu { get; set; }
        public int? ThuTu { get; set; }

        public bool IsActived { get; set; } = true;
    }
    public class PayrollAllowanceConfigModel
    {
        public Guid Id { get; set; }
        public Guid PhuCapId { get; set; }
        public string MaPhuCap { get; set; }
        public string TenPhuCap { get; set; }

        public int KieuTinh { get; set; }
        public int? TuThang { get; set; }
        public int? DenThang { get; set; }

        public Guid? ChucVuId { get; set; }
        public string TenChucVu { get; set; }

        public int DonViTinh { get; set; }
        public decimal SoTien { get; set; }
        public decimal? TyLe { get; set; }

        public bool IsTinhTheoNgayCong { get; set; }
        public bool IsActived { get; set; }
        public string GhiChu { get; set; }
    }
    public class BacLuongDetailModel
    {
        public Guid Id { get; set; }
        public Guid? ChucVuId { get; set; }
        public Guid? NgachLuongId { get; set; }

        public string MaBacLuong { get; set; }
        public string TenBacLuong { get; set; }
        public string TenGoi { get; set; }

        public int BacLuong { get; set; }
        public decimal HeSoLuong { get; set; }
        public decimal? MucLuong { get; set; }
        public int? LoaiLuong { get; set; }

        public string MaNgach { get; set; }
        public string TenNgach { get; set; }
        public string TenChucVu { get; set; }
    }

    public class BacLuongDefaultModel
    {
        public Guid Id { get; set; }
        public Guid? ChucVuId { get; set; }
        public string? TenChucVu { get; set; }
        public int BacLuong { get; set; }
        public decimal HeSoLuong { get; set; }
        public decimal? MucLuongCoSo { get; set; }
        public decimal? MucLuongApDung { get; set; }
        public string? GhiChu { get; set; }
        public string? TenNgach { get; set; }
    }

    public class PostNgachLuongRequest
    {
        public Guid? Id { get; set; }
        public string? MaNgach { get; set; }
        public string? TenNgach { get; set; }
        public string? GhiChu { get; set; }
        public int? ThuTu { get; set; }
        public bool IsActived { get; set; } = true;
    }

    public class PostNgachLuongGetListPagingRequest
    {
        public string? Keyword { get; set; }
        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
        public string? TextSearch { get; set; } = string.Empty;
    }
    public class PostBacLuongGetListPagingRequest
    {
        public Guid? ChucVuId { get; set; }
        public Guid? NgachLuongId { get; set; }
        public string? Keyword { get; set; }
        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
        public string? TextSearch { get; set; } = string.Empty;
    }

    public class PostBacLuongRequest
    {
        public Guid? Id { get; set; }
        public Guid? ChucVuId { get; set; }
        public Guid? NgachLuongId { get; set; }
        public string? MaBacLuong { get; set; }
        public string? Keyword { get; set; }
        public string? TenBacLuong { get; set; }

        public int BacLuong { get; set; }
        public decimal HeSoLuong { get; set; }
        public int SoThangXetNang { get; set; } = 36;

        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public int? ThuTu { get; set; }

        public string? GhiChu { get; set; }
        public bool IsActived { get; set; } = true;
        public int? LoaiLuong { get; set; }
    }
    public class PostQuaTrinhLuongRequest
    {
        public Guid? Id { get; set; }
        public Guid NhanSuId { get; set; }
        public DateTime TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public int? BacLuong { get; set; }
        public decimal? HeSoLuong { get; set; }
        public decimal? MucLuongCoSo { get; set; }
        public decimal? MucLuongApDung { get; set; }
        public Guid? CongThucLuongId { get; set; }
        public int? LoaiCongThuc { get; set; }
        public int LoaiDieuChinh { get; set; } = 3;
        public string? LyDo { get; set; }
    }


    public class QuaTrinhLuongDefaultModel
    {
        public Guid NhanSuId { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public Guid? ChucVuId { get; set; }
        public string? TenChucVu { get; set; }
        public int? BacLuong { get; set; }
        public decimal? HeSoLuong { get; set; }
        public Guid? LuongCoBanId { get; set; }
        public decimal? MucLuongCoBan { get; set; }
        public Guid? CongThucLuongId { get; set; }
        public int? LoaiCongThuc { get; set; }
        public string? TenCongThuc { get; set; }
        public decimal? MucLuongApDung { get; set; }
    }
    public class PostThongTinNhanSuRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public bool DaCoTaiKhoan { get; set; } = false;
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public DateTime? NgaySinh { get; set; }
        public int? GioiTinhId { get; set; }

        public Guid? DonViId { get; set; }

        public Guid? PhongBanId { get; set; }

        public Guid? PhuCapId { get; set; }

        public Guid? ChucVuId { get; set; }
        public string? CCCD { get; set; }
        public DateTime? NgayCap { get; set; }
        public string? NoiCap { get; set; }
        public int? QuocTichId { get; set; }
        public Guid? DanTocId { get; set; }
        public Guid? NgachLuongId { get; set; }
        public Guid? BacLuongId { get; set; }



        public Guid? TonGiaoId { get; set; }
        public string? MaSoThueCaNhan { get; set; }

        public string? ThuongTru { get; set; }
        public string? SoDienThoai { get; set; }

        public string? Email { get; set; }

        /// <summary>
        /// 1: Đại học 2: Cao đẳng 3: Trung cấp
        /// </summary>
        public int? TrinhDoHocVanId { get; set; }
        public int? LoaiNhanVienId { get; set; }

        public DateTime? NgayVaoCty { get; set; }
        public DateTime? NgayKyHopDong { get; set; }

        public double? MucLuong { get; set; }
        public bool? IsActived { get; set; }
        public double? BacLuong { get; set; }

        /// <summary>
        /// 1: Thử việc 2: Xác định thời hạn 3: Không xác định thời hạn
        /// </summary>
        public int? LoaiHopDongId { get; set; }
        public DateTime? NgayKetThucHopDong { get; set; }

        /// <summary>
        /// 1: Chuyển khoản 2: Tiền mặt
        /// </summary>
        public int? HinhThucTraLuong { get; set; }
        public int? ThuTu { get; set; } = 31;

        public string? SoTaiKhoan { get; set; }

        public string? NganHang { get; set; }

        public string? ChiNhanh { get; set; }
        public string? HinhAnh { get; set; }
        public List<PostNhanSu_LuongCoBanRequest> ListLuongCoBan { get; set; } = new List<PostNhanSu_LuongCoBanRequest>();
        public List<PostThongTinNhanSu_PhuCapRequest> ListPhuCap { get; set; } = new List<PostThongTinNhanSu_PhuCapRequest>();
        public List<PostDienBienBacLuongRequest> ListDienBienBacLuong { get; set; } = new List<PostDienBienBacLuongRequest>();
        public List<PostDienBienChucDanhRequest> ListDienBienChucDanh { get; set; } = new List<PostDienBienChucDanhRequest>();
        public List<PostQuanLyHopDongRequest> ListHopDong { get; set; } = new List<PostQuanLyHopDongRequest>();
        public List<PostQuaTrinhDaoTaoRequest> ListQuaTrinhDaoTao { get; set; } = new List<PostQuaTrinhDaoTaoRequest>();
        public List<PostNhanSu_QuanHeGiaDinhRequest> ListQuanHeGiaDinh { get; set; } = new List<PostNhanSu_QuanHeGiaDinhRequest>();
        public List<PostNhanSu_ViTriCongTacRequest> ListViTriCongTac { get; set; } = new List<PostNhanSu_ViTriCongTacRequest>();
        public List<PostNhanSu_ViTriCongTacRequest> ListTheoDoiCongTacNghiHuu { get; set; } = new List<PostNhanSu_ViTriCongTacRequest>();
        public List<MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos.MODELQuyetDinhDaoTaoBoiDuong_NhanSu> ListQuaTrinhBoiDuong { get; set; } = new List<MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos.MODELQuyetDinhDaoTaoBoiDuong_NhanSu>();
        public List<PostNhanSu_QuaTrinh_CongTacRequest> ListQuaTrinhCongTac { get; set; } = new List<PostNhanSu_QuaTrinh_CongTacRequest>();
        public List<PostNhanSu_DanhHieu_PhongTangRequest> ListDanhHieuPhongTang { get; set; } = new List<PostNhanSu_DanhHieu_PhongTangRequest>();
        public List<PostNhanSu_LichSu_PhapLuatRequest> ListLichSuPhapLuat { get; set; } = new List<PostNhanSu_LichSu_PhapLuatRequest>();
        public List<PostNhanSu_NuocNgoai_DaDiRequest> ListDiNuocNgoai { get; set; } = new List<PostNhanSu_NuocNgoai_DaDiRequest>();
        public List<PostNhanSu_QuaTrinh_LichSuRequest> ListQuaTrinhLichSu { get; set; } = new List<PostNhanSu_QuaTrinh_LichSuRequest>();
        public List<MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos.MODELKhenThuongKyLuat> ListKhenThuong { get; set; } = new List<MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos.MODELKhenThuongKyLuat>();
        public List<MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos.MODELKhenThuongKyLuat> ListKyLuat { get; set; } = new List<MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos.MODELKhenThuongKyLuat>();
        public bool IsView { get; set; } = false;
        public bool IsChangeProfile { get; set; } = false;
        public decimal? HeSoLuong { get; set; }
        public bool? IsChamCong { get; set; }

        // Bổ xung trường mới theo nhân sự Chế biến than
        public string? TenGoiKhac { get; set; }

        public string? NoiSinh { get; set; }

        public string? NoiDangKyKhaiSinh { get; set; }

        public string? QueQuan { get; set; }

        public string? NguyenQuan { get; set; }

        public string? NoiTamTru { get; set; }

        public string? NoiOHienTai { get; set; }

        public int? TinhTrangHonNhan { get; set; }

        public string? ChuTaiKhoan { get; set; }

        public bool? IsDangVien { get; set; }

        public string? MaSoBHXH { get; set; }

        public DateTime? NgayCapSoBHXH { get; set; }

        public Guid? ChucDanhId { get; set; }

        public string? CongViecChinhDuocGiao { get; set; }

        public string? SoTruongCongTac { get; set; }

        public string? BacTho { get; set; }

        public int? TrinhDoChuyenMonId { get; set; }

        public string? TrinhDoChuyenMonKhac { get; set; }

        public string? ChuyenMonNghiepVu { get; set; }

        public string? LyLuanChinhTri { get; set; }

        public string? NgoaiNgu { get; set; }

        public string? TinHoc { get; set; }

        public int? QuanLyNhaNuocId { get; set; }

        public string? NgayThamGiaTCCTXH { get; set; }

        public DateTime? NgayNhapNgu { get; set; }

        public DateTime? NgayXuatNgu { get; set; }

        public string? ToChucXaHoiKhac { get; set; }

        public string? ThuongBinhLoai { get; set; }

        public string? GiaDinhLietSi { get; set; }

        public string? GiaDinhCoCong { get; set; }

        public string? TinhTrangSucKhoe { get; set; }

        public string? ChieuCao { get; set; }

        public double? CanNang { get; set; }

        public string? NhomMau { get; set; }
    }

    // [06/12/2026] Chuẩn hoá + kiểm dạng SĐT / CCCD dùng chung (validator hồ sơ, Insert, nhập file nhân sự).
    public static class NhanSuChuanHoa
    {
        // CCCD: bỏ dấu cách / chấm / gạch → chỉ còn chữ số
        public static string CCCD(string? s) =>
            string.IsNullOrWhiteSpace(s) ? "" : System.Text.RegularExpressions.Regex.Replace(s.Trim(), @"[\s\.\-]", "");

        // SĐT: bỏ dấu cách / chấm / gạch / ngoặc; +84xxxxxxxxx hoặc 84xxxxxxxxx (11 số) → 0xxxxxxxxx
        public static string SDT(string? s)
        {
            if (string.IsNullOrWhiteSpace(s)) return "";
            var t = System.Text.RegularExpressions.Regex.Replace(s.Trim(), @"[\s\.\-\(\)]", "");
            if (t.StartsWith("+84")) t = "0" + t.Substring(3);
            else if (t.StartsWith("84") && t.Length == 11) t = "0" + t.Substring(2);
            return t;
        }

        public static bool CCCDHopLe(string? s) => System.Text.RegularExpressions.Regex.IsMatch(CCCD(s), @"^([0-9]{9}|[0-9]{12})$");
        public static bool SDTHopLe(string? s) => System.Text.RegularExpressions.Regex.IsMatch(SDT(s), @"^0[0-9]{9}$");
    }

    public class PostThongTinNhanSuRequestValidator : AbstractValidator<PostThongTinNhanSuRequest>
    {
        private const string TAB = "Thông tin chung";

        public PostThongTinNhanSuRequestValidator()
        {
            RuleFor(x => x.MaNhanSu)
                .NotEmpty().When(x => x.IsEdit).WithMessage($"{TAB}: Mã nhân sự bắt buộc nhập");

            RuleFor(x => x.HoTen)
                .NotEmpty().WithMessage($"{TAB}: Họ và tên bắt buộc nhập");

            // [06/12/2026] SĐT + CCCD: BẮT BUỘC khi THÊM MỚI (IsEdit = false — đúng nhánh FE Post gọi insert).
            // Hồ sơ cũ khi SỬA thiếu/sai dạng → FE chỉ cảnh báo đỏ, vẫn cho lưu (quyết định chủ dự án 06/12).
            // Kiểm trên giá trị đã chuẩn hoá (bỏ dấu cách/chấm/gạch; +84 → 0) — xem NhanSuChuanHoa.
            RuleFor(x => x.CCCD)
                .NotEmpty().When(x => !x.IsEdit).WithMessage($"{TAB}: Số CCCD / Định danh bắt buộc nhập khi thêm mới")
                .Must(c => NhanSuChuanHoa.CCCDHopLe(c)).When(x => !x.IsEdit && !string.IsNullOrWhiteSpace(x.CCCD))
                .WithMessage($"{TAB}: Số CCCD phải đúng 12 chữ số (hoặc CMND cũ 9 chữ số)");

            RuleFor(x => x.NgaySinh)
                .NotNull().WithMessage($"{TAB}: Ngày sinh bắt buộc nhập");

            RuleFor(x => x.GioiTinhId)
                .NotNull().WithMessage($"{TAB}: Giới tính bắt buộc nhập");

            RuleFor(x => x.SoDienThoai)
                .NotEmpty().When(x => !x.IsEdit).WithMessage($"{TAB}: Số điện thoại di động bắt buộc nhập khi thêm mới")
                .Must(s => NhanSuChuanHoa.SDTHopLe(s)).When(x => !x.IsEdit && !string.IsNullOrWhiteSpace(x.SoDienThoai))
                .WithMessage($"{TAB}: Số điện thoại phải gồm 10 chữ số, bắt đầu bằng 0");

            RuleFor(x => x.Email)
                .NotEmpty().WithMessage($"{TAB}: Email liên hệ bắt buộc nhập")
                .EmailAddress().When(x => !string.IsNullOrEmpty(x.Email))
                .WithMessage($"{TAB}: Email không đúng định dạng");

            RuleFor(x => x.DonViId)
                .Must(x => x.HasValue && x.Value != Guid.Empty)
                .WithMessage($"{TAB}: Đơn vị công tác bắt buộc nhập");

            RuleFor(x => x.PhongBanId)
                .Must(x => x.HasValue && x.Value != Guid.Empty)
                .WithMessage($"{TAB}: Phòng ban trực thuộc bắt buộc nhập");

            RuleFor(x => x.ChucVuId)
                .Must(x => x.HasValue && x.Value != Guid.Empty)
                .WithMessage($"{TAB}: Chức vụ quản lý bắt buộc nhập");

            RuleFor(x => x.LoaiNhanVienId)
                .NotNull().WithMessage($"{TAB}: Loại nhân viên bắt buộc nhập");

            RuleFor(x => x.LoaiHopDongId)
                .NotNull().WithMessage($"{TAB}: Loại hợp đồng bắt buộc nhập");

            RuleFor(x => x.NgayKyHopDong)
                .NotNull().WithMessage($"{TAB}: Ngày ký hợp đồng bắt buộc nhập");

            RuleFor(x => x.NgayVaoCty)
                .NotNull().WithMessage($"{TAB}: Ngày vào công ty bắt buộc nhập");

            RuleFor(x => x.TrinhDoChuyenMonKhac)
                .NotEmpty().When(x => x.TrinhDoChuyenMonId == 7)
                .WithMessage($"{TAB}: Chuyên môn khác bắt buộc nhập khi chọn 'Khác'");

            RuleFor(x => x.IsActived)
                .NotNull().WithMessage($"{TAB}: Trạng thái công tác bắt buộc nhập");

            RuleFor(x => x.IsChamCong)
                .NotNull().WithMessage($"{TAB}: Tính chấm công bắt buộc nhập");
        }
    }
}
