namespace MODELS.QUANLYNHANSU.PAYROLL.Dtos
{
    #region Qua Trinh Tang Luong
    public class NhanSuLuongInfoModel
    {
        public Guid? NhanSuId { get; set; }
        public Guid? ChucVuId { get; set; }
        public string TenChucVu { get; set; }
        public Guid? ThangBangLuongVTVLId { get; set; }
        public string MaVTVL { get; set; }
        public string TenVTVL { get; set; }
        public int SoBacLuong { get; set; }
    }
    public class NhanSuLuongInfoRequest
    {
        public Guid? NhanSuId { get; set; }

    }


    public class QuaTrinhTangLuongReportModel
    {
        public int STT { get; set; }

        public Guid NhanSuId { get; set; }

        public Guid? QuaTrinhBacLuongId { get; set; }

        /*
         * Store có trả cột ThuTu.
         * Cần khai báo để khớp hoàn toàn kết quả stored procedure.
         */
        public int ThuTu { get; set; }

        public string STTDisplay { get; set; } = string.Empty;

        public string MaNhanSu { get; set; } = string.Empty;

        public string HoTen { get; set; } = string.Empty;

        public string HoTenDisplay { get; set; } = string.Empty;

        public DateTime? TuNgay { get; set; }

        /*
         * NULL nghĩa là quá trình đang còn hiệu lực.
         */
        public DateTime? DenNgay { get; set; }

        public string TuThang { get; set; } = string.Empty;

        public string DenThang { get; set; } = string.Empty;

        public Guid? ChucVuId { get; set; }

        public string TenChucVu { get; set; } = string.Empty;

        public Guid? ThangBangLuongVTVLId { get; set; }

        public string MaVTVL { get; set; } = string.Empty;

        public string TenVTVL { get; set; } = string.Empty;

        public int? BacLuong { get; set; }

        public int? TongBac { get; set; }

        public decimal? HeSoLuong { get; set; }

        public decimal? MucLuongCoSo { get; set; }

        public decimal? MucLuongApDung { get; set; }

        public int? LoaiDieuChinh { get; set; }

        public bool TuDongTang { get; set; }

        public DateTime? NgayDuKienTangBac { get; set; }

        public bool ChuaXetLuong { get; set; }

        public bool IsChuaXetLuong { get; set; }

        public bool ChuaCoQuaTrinhLuong { get; set; }

        /*
         * Store mới có trả cột này.
         * DenNgay NULL và TuNgay <= ngày báo cáo thì IsDangApDung = true.
         */
        public bool IsDangApDung { get; set; }

        public DateTime? NgayDuKienNangLuong { get; set; }

        public DateTime? NgayXetNangLuong { get; set; }

        public DateTime? DenHanNangLuong { get; set; }

        public int? SoThangXetNang { get; set; }

        public int? SoThangNangLuong { get; set; }

        public bool IsQuaTrinhMoiNhat { get; set; }

        public string BacDongXLmin { get; set; } = string.Empty;

        public string MucDong { get; set; } = string.Empty;

        public string Bac1 { get; set; } = string.Empty;

        public string Bac2 { get; set; } = string.Empty;

        public string Bac3 { get; set; } = string.Empty;

        public string Bac4 { get; set; } = string.Empty;

        public string Bac5 { get; set; } = string.Empty;

        public string Bac6 { get; set; } = string.Empty;

        public string Bac7 { get; set; } = string.Empty;

        public string Bac8 { get; set; } = string.Empty;

        public string Bac9 { get; set; } = string.Empty;

        public string BacLuongText { get; set; } = string.Empty;

        public string LyDo { get; set; } = string.Empty;
    }



    public class QuaTrinhBacLuongModel
    {
        public Guid? Id { get; set; }

        public Guid NhanSuId { get; set; }

        public Guid? ChucVuId { get; set; }

        public Guid? ThangBangLuongVTVLId { get; set; }

        public DateTime? TuNgay { get; set; }

        public DateTime? DenNgay { get; set; }

        public int BacLuong { get; set; }

        public decimal? HeSoLuong { get; set; }

        public decimal? MucLuongCoSo { get; set; }

        public decimal? MucLuongApDung { get; set; }

        public int LoaiDieuChinh { get; set; }

        public string? LyDo { get; set; }

        public bool TuDongTang { get; set; }

        public string? TenNhanSu { get; set; }

        public string? TenChucVu { get; set; }

        public string? MaVTVL { get; set; }

        public string? TenVTVL { get; set; }

        public int SoBacLuong { get; set; }
    }

    public class PostQuaTrinhBacLuongSaveRequest
    {
        public Guid? Id { get; set; }

        public Guid NhanSuId { get; set; }

        public Guid ChucVuId { get; set; }

        public Guid ThangBangLuongVTVLId { get; set; }

        public DateTime TuNgay { get; set; }

        public DateTime? DenNgay { get; set; }

        public int BacLuong { get; set; }

        public decimal? HeSoLuong { get; set; }

        public decimal? MucLuongCoSo { get; set; }

        public decimal? MucLuongApDung { get; set; }

        public int LoaiDieuChinh { get; set; }

        public string? LyDo { get; set; }

        public bool TuDongTang { get; set; }
        public bool IsManualSalaryInput { get; set; }

        public string GhiChuNhapTrucTiep { get; set; }
    }
    public class ChucVuLuongInfoModel
    {
        public Guid ChucVuId { get; set; }

        public string TenChucVu { get; set; } = string.Empty;

        public Guid? ThangBangLuongVTVLId { get; set; }

        public string MaVTVL { get; set; } = string.Empty;

        public string TenVTVL { get; set; } = string.Empty;

        public int SoBacLuong { get; set; }

        public decimal? Bac1 { get; set; }

        public decimal? MucTangMoiBac { get; set; }

        public int? SoNamXetNangBac { get; set; }
    }
    #endregion

    #region Thang bang luong
    public class SalaryScaleHeaderModel
    {
        public DateTime? NgayApDung { get; set; }
        public Guid? MucLuongCoSoId { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public decimal MucLuongCoSo { get; set; }
        public string CanCuPhapLy { get; set; }
        public string GhiChu { get; set; }
    }

    public class SalaryScaleRowModel
    {
        public DateTime? NgayApDung { get; set; }
        public Guid? MucLuongCoSoId { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public decimal MucLuongCoSo { get; set; }
        public string CanCuPhapLy { get; set; }
        public string GhiChu { get; set; }

        public int STT { get; set; }
        public Guid VTVLId { get; set; }
        public string MaVTVL { get; set; }
        public string TenVTVL { get; set; }
        public decimal Bac1 { get; set; }
        public decimal MucTangMoiBac { get; set; }
        public int SoBacLuong { get; set; }

        public Guid? BacId { get; set; }
        public string TenBac { get; set; }
        public int ThuTuBac { get; set; }

        public decimal HeSoLuong { get; set; }
        public decimal MucLuong { get; set; }
        public string DanhSachChucVu { get; set; }
        public int SoLuongChucVu { get; set; }
    }

    public class SalaryScaleSheetVm
    {
        public SalaryScaleHeaderModel Header { get; set; } = new SalaryScaleHeaderModel();
        public List<SalaryScaleRowModel> Rows { get; set; } = new List<SalaryScaleRowModel>();
    }

    public class SalaryScaleVtvlModel
    {
        public Guid? Id { get; set; }

        public string MaVTVL { get; set; } = string.Empty;

        public string TenVTVL { get; set; } = string.Empty;

        /// <summary>
        /// Giá trị hệ số tại bậc 1.
        /// </summary>
        public decimal Bac1 { get; set; } = 1M;

        /// <summary>
        /// Tỷ lệ tăng của mỗi bậc tiếp theo.
        /// Ví dụ: 0.05 tương ứng tăng 5%.
        /// </summary>
        public decimal MucTangMoiBac { get; set; } = 0.05M;

        /// <summary>
        /// Tổng số bậc lương của vị trí việc làm.
        /// </summary>
        public int SoBacLuong { get; set; } = 7;

        public int ThuTu { get; set; }

        public string GhiChu { get; set; } = string.Empty;

        /// <summary>
        /// Tổng số chức vụ đang được gắn với vị trí việc làm.
        /// </summary>
        public int SoLuongChucVu { get; set; }

        /// <summary>
        /// Chuỗi tên các chức vụ đang được gắn với vị trí việc làm.
        /// Thuộc tính này chủ yếu dùng để hiển thị danh sách hoặc báo cáo.
        /// </summary>
        public string DanhSachChucVu { get; set; } = string.Empty;

        /// <summary>
        /// Danh sách ID chức vụ đang được gắn với vị trí việc làm.
        /// Dùng để thiết lập giá trị cho MultiSelect và gửi dữ liệu khi lưu.
        /// </summary>
        public List<Guid> ChucVuIds { get; set; } = new();

        /// <summary>
        /// Nguồn dữ liệu chức vụ dùng cho MultiSelect.
        /// </summary>
        public List<SalaryScaleChucVuOptionModel> DanhSachChucVuOptions { get; set; }
            = new();

        /// <summary>
        /// Xác định model đang ở trạng thái cập nhật.
        /// </summary>
        public bool IsEdit =>
            Id.HasValue &&
            Id.Value != Guid.Empty;
    }

    public class SalaryScaleChucVuOptionModel
    {
        public Guid Id { get; set; }

        public string MaChucVu { get; set; } = string.Empty;

        public string TenChucVu { get; set; } = string.Empty;

        /// <summary>
        /// Nội dung hiển thị trên MultiSelect.
        /// </summary>
        public string TenHienThi
        {
            get
            {
                var maChucVu = MaChucVu?.Trim();
                var tenChucVu = TenChucVu?.Trim() ?? string.Empty;

                if (string.IsNullOrWhiteSpace(maChucVu))
                {
                    return tenChucVu;
                }

                if (string.IsNullOrWhiteSpace(tenChucVu))
                {
                    return maChucVu;
                }

                return $"{maChucVu} - {tenChucVu}";
            }
        }
    }
    #endregion

    #region dashboard ca nhan
    public class PersonalDashboardModel
    {
        public bool Success { get; set; }
        public string Message { get; set; }

        public Guid NhanSuId { get; set; }
        public string MaNhanSu { get; set; }
        public string HoTen { get; set; }
        public string ChucVu { get; set; }
        public string PhongBan { get; set; }

        public DateTime? NgayVaoCty { get; set; }
        public DateTime? NgayKyHopDong { get; set; }
        public int SoThangLamViec { get; set; }

        public string BacLuongText { get; set; }
        public decimal HeSoLuong { get; set; }

        public string LoaiLuongText { get; set; }
        public decimal LuongCoBan { get; set; }
        public decimal TongThuNhap { get; set; }
        public decimal ThucLinh { get; set; }

        public decimal SoNgayCongChuan { get; set; }
        public decimal SoNgayCongThucTe { get; set; }

        public decimal TienOT { get; set; }
        public decimal TienKPI { get; set; }

        public decimal SoGioCong { get; set; }
        public decimal SoGioOT { get; set; }
        public decimal SoGioOTWeekend { get; set; }
        public decimal SoNgayChamCong { get; set; }
        public decimal TongGioHuongLuong { get; set; }
        public decimal TongGioKhongHuongLuong { get; set; }
        public decimal TongSoGioCongTieuChuan { get; set; }
        public decimal TongSoNgayCongTieuChuan { get; set; }

        public int TongCongViec { get; set; }
        public int CongViecTon { get; set; }
        public int DangLam { get; set; }
        public int ChoTest { get; set; }
        public int ChoXacNhan { get; set; }
        public int HoanThanh { get; set; }
        public int Loi { get; set; }
        public int QuaHan { get; set; }
    }

    public class PersonalDashboardChartModel
    {
        public int Thang { get; set; }
        public string Label { get; set; }
        public decimal ThucLinh { get; set; }
        public decimal TongThuNhap { get; set; }
        public decimal SoNgayCong { get; set; }
        public decimal SoGioOT { get; set; }
    }
    #endregion
    #region Luong mac dinh
    public class HRCauHinhLuongNhanSuModel
    {
        public int STT { get; set; }

        public Guid NhanSuId { get; set; }

        public int ThuTu { get; set; }

        public string MaNhanSu { get; set; }

        public string HoTen { get; set; }

        public string TenChucVu { get; set; }

        public string TenPhongBan { get; set; }

        public int? LoaiNhanVienId { get; set; }
        public int? BacLuong { get; set; }

        public string LoaiNhanVienText { get; set; }

        public string BacLuongText { get; set; }

        public decimal? HeSoLuong { get; set; }

        public decimal? MucLuongCoSo { get; set; }

        public decimal? MucLuong { get; set; }

        public bool? IsChamCong { get; set; }

        public string IsChamCongText { get; set; }
    }
    #endregion
    #region Tang ca
    public class TangCaThangModel
    {
        public Guid Id { get; set; }
        public Guid NhanSuId { get; set; }

        public string MaNhanSu { get; set; }
        public string HoTen { get; set; }
        public string TenPhongBan { get; set; }
        public string VTVL { get; set; }

        public int? LoaiNhanVienId { get; set; }

        public int Nam { get; set; }
        public int Thang { get; set; }

        public decimal MucLuongCB { get; set; }
        public decimal SoNgayCongChuan { get; set; }
        public decimal MucLuongGio { get; set; }

        public decimal SoGioOT { get; set; }
        public decimal ThanhTienOTThuong { get; set; }
        public decimal TangThemOTThuong { get; set; }

        public decimal SoGioOTWeekend { get; set; }
        public decimal ThanhTienOTWeekend { get; set; }
        public decimal TangThemOTWeekend { get; set; }

        public decimal TongThanhTien { get; set; }
        public decimal TongTangThem { get; set; }
        public decimal TongThucLanh { get; set; }

        public int TrangThaiDuyet { get; set; }
        public string TrangThaiDuyetText { get; set; }

        public DateTime? NgayDuyet { get; set; }
        public string NguoiDuyet { get; set; }
        public string GhiChu { get; set; }
    }
    #endregion

    #region Tam ung
    public class ChiTamUngNhanSuModel
    {
        public Guid Id { get; set; }
        public Guid NhanSuId { get; set; }

        public int Nam { get; set; }
        public int STT { get; set; }
        public int Thang { get; set; }

        public DateTime? NgayChi { get; set; }

        public string MaNhanSu { get; set; }
        public string HoTen { get; set; }

        public string SoTaiKhoan { get; set; }
        public string TenDonViThuHuong { get; set; }
        public string NganHangThuHuong { get; set; }

        public decimal SoTien { get; set; }
        public string ChiTietThanhToan { get; set; }
        public string GhiChu { get; set; }
    }
    #endregion
    #region bao hiem
    public class BaoHiemTrichNopModel
    {
        public Guid? Id { get; set; }
        public Guid? NhanSuId { get; set; }

        public int STT { get; set; }

        public string MaNhanSu { get; set; }
        public string HoTen { get; set; }

        public decimal TongQuyLuong { get; set; }

        public decimal BHXH_NLD { get; set; }
        public decimal BHXH_DV { get; set; }

        public decimal BHYT_NLD { get; set; }
        public decimal BHYT_DV { get; set; }

        public decimal BHTN_NLD { get; set; }
        public decimal BHTN_DV { get; set; }

        public decimal TongNLD { get; set; }
        public decimal TongDV { get; set; }

        public decimal TongNop { get; set; }

        public string GhiChu { get; set; }
    }
    #endregion
    #region Tong hop luong
    public class PayrollMonthlyTrackingModel
    {
        public int Nam { get; set; }
        public int Thang { get; set; }

        public Guid NhanSuId { get; set; }
        public string MaNhanSu { get; set; }
        public string HoTen { get; set; }
        public string VTVL { get; set; }
        public string LoaiLuong { get; set; }

        public decimal LuongCoBan { get; set; }
        public decimal BaoHiem { get; set; }
        public decimal PhuCap { get; set; }
        public decimal LuongKhoan { get; set; }
        public decimal TongLuong { get; set; }

        public decimal TongLuongThangTruoc { get; set; }
        public decimal ChenhLech { get; set; }
        public decimal TyLeTangGiam { get; set; }

        public decimal NgayCong { get; set; }
        public decimal NgayCongChuan { get; set; }

        public int TrangThaiDuyet { get; set; }
    }

    public class PostPayrollTrackingRequest
    {
        public int Nam { get; set; }
        public Guid? PhongBanId { get; set; }
        public string Keyword { get; set; }
    }
    #endregion

    #region Luong khoan
    public class LuongKhoanCheckExistsModel
    {
        public bool IsExists { get; set; }
        public bool IsKhoaDuLieu { get; set; }
        public int TotalRow { get; set; }
    }

    public class LuongKhoanModel
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        public int STT { get; set; }

        public string MaNhanSu { get; set; }

        public string HoTen { get; set; }

        public string ViecKhoan { get; set; }

        public int? LoaiNhanVienId { get; set; }

        public string LoaiNhanVienText { get; set; }

        public int Nam { get; set; }

        public int Thang { get; set; }

        /*
            NULL hoặc true:
                chấm công

            false:
                không chấm công
        */
        public bool? IsChamCong { get; set; }

        public decimal? SoNgayLamViecQuyDinh { get; set; }

        /*
            Mức lương / mức khoán
        */
        public decimal? MucTienCongKhoan { get; set; }

        /*
            Số ngày công hiển thị
        */
        public decimal? SoNgayCong { get; set; }

        /*
            Ngày làm việc thực tế
        */
        public decimal? NgayLamViec { get; set; }

        /*
            Thành tiền trước điều chỉnh
        */
        public decimal ThanhTien { get; set; }

        /*
            Nghỉ / tăng thêm
        */
        public decimal NgayNghiTangThem { get; set; }

        /*
            Tổng thực lãnh
        */
        public decimal TongThucLanh { get; set; }

        public string GhiChu { get; set; }

        /*
            Khóa dữ liệu tháng
        */
        public bool IsKhoaDuLieu { get; set; }
    }
    public class KhoanNgayNghiTangThemModel
    {
        public Guid Id { get; set; }
        public Guid NhanSuId { get; set; }
        public string HoTen { get; set; }
        public string ViecKhoan { get; set; }

        public int Nam { get; set; }
        public int Thang { get; set; }

        public decimal SoTien { get; set; }
        public string GhiChu { get; set; } = "";

        public DateTime? NgayTao { get; set; }
        public string NguoiTao { get; set; }
    }
    #endregion

    #region Ngay lam viec
    public class NhanSuNgayLamViecThangModel
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        public string? MaNhanSu { get; set; }

        public string? HoTen { get; set; }

        public Guid? PhongBanId { get; set; }

        public int Nam { get; set; }

        public int Thang { get; set; }

        public decimal SoNgayLamViecQuyDinh { get; set; }

        public decimal SoNgayLamViecNhanSu { get; set; }

        public decimal? SoNgayDieuChinh { get; set; }

        public decimal SoNgayTinhLuong { get; set; }

        public decimal SoGioTieuChuan { get; set; }

        public string? LyDoDieuChinh { get; set; }

        public string? GhiChu { get; set; }

        public int TrangThaiChot { get; set; }

        public string? TenTrangThaiChot { get; set; }

        public bool IsKhoa { get; set; }

        public DateTime? NgayChotCong { get; set; }

        public string? NguoiChotCong { get; set; }

        public DateTime? NgayChotLuong { get; set; }

        public string? NguoiChotLuong { get; set; }

        public DateTime? NgayMoKhoa { get; set; }

        public string? NguoiMoKhoa { get; set; }

        public string? LyDoMoKhoa { get; set; }
    }


    public class ThangCongModel
    {
        public Guid Id { get; set; }

        public int Nam { get; set; }

        public int Thang { get; set; }

        public DateTime TuNgay { get; set; }

        public DateTime DenNgay { get; set; }

        public Guid? ChinhSachNgayCongId { get; set; }

        public string? MaChinhSach { get; set; }

        public string? TenChinhSach { get; set; }

        public int TongNgayTrongThang { get; set; }

        public int SoNgayThuBay { get; set; }

        public int SoNgayChuNhat { get; set; }

        public decimal SoCongTheoLich { get; set; }

        public decimal SoNgayNghiLe { get; set; }

        public decimal SoNgayNghiBu { get; set; }

        public decimal SoNgayLamBu { get; set; }

        public decimal SoNgayCongChuan { get; set; }

        public string? GhiChu { get; set; }

        public bool IsKhoa { get; set; }
    }
    public class ThangCongDetailModel
    {
        public DateTime Ngay { get; set; }

        public string? Thu { get; set; }

        public decimal CongTheoChinhSach { get; set; }

        public decimal SoCongTinhLuong { get; set; }

        public string? TrangThaiNgay { get; set; }

        public bool IsNgayCong { get; set; }

        public string? TenNgay { get; set; }

        public string? GhiChu { get; set; }
    }
    public class NgayNghiLeModel
    {
        public Guid Id { get; set; }

        public DateTime Ngay { get; set; }

        public string? TenNgay { get; set; }

        public int LoaiNgay { get; set; }

        public int Nam { get; set; }

        public string? GhiChu { get; set; }

        public bool IsActived { get; set; }
    }

    #endregion
    #region Muc luong co so
    public class MucLuongCoSoModel
    {
        public Guid? Id { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public decimal? MucLuongCoSo { get; set; }
        public string CanCuPhapLy { get; set; }
        public string GhiChu { get; set; }
        public bool IsActived { get; set; } = true;

        public DateTime? NgayTao { get; set; }
        public string NguoiTao { get; set; }
        public DateTime? NgaySua { get; set; }
        public string NguoiSua { get; set; }
    }

    public class PostMucLuongCoSoGetListPagingRequest
    {
        public string Keyword { get; set; }
        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }

    public class PostMucLuongCoSoRequest
    {
        public Guid? Id { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public decimal? MucLuongCoSo { get; set; }
        public string CanCuPhapLy { get; set; }
        public string GhiChu { get; set; }
        public bool IsActived { get; set; } = true;
    }
    #endregion
    #region Bac luong và hệ số áp dụng

    public class SalaryGradeDashboardSummaryModel
    {
        public int TongNhanSu { get; set; }
        public int DaCoBacLuong { get; set; }
        public int ChuaCoBacLuong { get; set; }
        public int SapDenHan { get; set; }
        public int DenHan { get; set; }
        public int DaDatBacCuoi { get; set; }
    }

    public class SalaryGradeAlertModel
    {
        public Guid NhanSuId { get; set; }
        public Guid? QuaTrinhLuongId { get; set; }

        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }

        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }

        public int? BacSo { get; set; }
        public int? TongBac { get; set; }
        public string? BacLuongText { get; set; }

        public decimal? HeSoLuong { get; set; }

        public int? SoThangGiuBac { get; set; }
        public string? TrangThaiCanhBao { get; set; }

        public int? BacSoDeXuat { get; set; }
        public int? TongBacDeXuat { get; set; }
        public string? BacLuongTextDeXuat { get; set; }
        public decimal? HeSoLuongDeXuat { get; set; }

        public DateTime? NgayDuKienNangBac { get; set; }

        public int? DiemAI { get; set; }
        public string? KetLuanAI { get; set; }
    }

    public class ApproveSalaryGradeRequest
    {
        public Guid NhanSuId { get; set; }
        public DateTime NgayApDung { get; set; }
        public int BacSoMoi { get; set; }
        public int TongBac { get; set; }
        public decimal HeSoLuongMoi { get; set; }
        public string? LyDo { get; set; }
    }
    public class SalaryGradeHistoryModel
    {
        public Guid? Id { get; set; }

        public Guid? NhanSuId { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }

        public DateTime? TuNgay { get; set; } = DateTime.Today;
        public DateTime? DenNgay { get; set; }

        public int? BacSo { get; set; }      // Bậc chính
        public int? TongBac { get; set; }    // Tổng bậc

        public string? BacLuongText { get; set; } // auto

        public decimal? HeSoLuong { get; set; }

        public string? LyDo { get; set; }

        public bool IsActived { get; set; } = true;
    }

    public class PostSalaryGradeHistoryGetListPagingRequest
    {
        public Guid? NhanSuId { get; set; }
        public Guid? NgachLuongId { get; set; }
        public bool? IsActived { get; set; }
        public string? Keyword { get; set; }

        public int PageIndex { get; set; } = 1;
        public int RowPerPage { get; set; } = 20;
    }
    #endregion
    #region Bao hiem
    public class InsuranceConfigModel
    {
        public Guid Id { get; set; }

        public DateTime TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }

        public decimal TyLeBhxhNld { get; set; }
        public decimal TyLeBhxhDv { get; set; }

        public decimal TyLeBhytNld { get; set; }
        public decimal TyLeBhytDv { get; set; }

        public decimal TyLeBhtnNld { get; set; }
        public decimal TyLeBhtnDv { get; set; }

        public decimal? TyLeKpcdDv { get; set; }
        public decimal TyLeBhKhauTru { get; set; } = 10.5M;

        public string GhiChu { get; set; }
        public bool IsActived { get; set; }
    }
    #endregion

    #region Doc hai
    public class PCDocHaiModel
    {
        public Guid Id { get; set; }
        public string? TenPhuCap { get; set; }
        public int? LoaiPhuCap { get; set; }
        public decimal? SoTien { get; set; }
        public decimal? TyLe { get; set; }
        public int? DonViTinh { get; set; } // 1: %, 2: VNĐ
        public bool IsTinhTheoNgayCong { get; set; }
        public string? GhiChu { get; set; }
        public int? ThuTu { get; set; }
        public bool IsActived { get; set; }
        public string? TenGoi { get; set; }
        public DateTime? NgayApDung { get; set; }
    }
    #endregion

    #region PCComTruaModel
    public class PCComTruaModel
    {
        public int STT { get; set; }
        public Guid Id { get; set; }
        public Guid PhuCapId { get; set; }

        public int? KieuTinh { get; set; }
        public int? TuThang { get; set; }
        public int? DenThang { get; set; }

        public string DonViTinh { get; set; }
        public decimal SoTien { get; set; }
        public bool IsTinhTheoNgayCong { get; set; }

        public string GhiChu { get; set; }
        public int? ThuTu { get; set; }
        public bool IsActived { get; set; }
        public DateTime? NgayTao { get; set; }

        public bool IsTrungMoc { get; set; }
        public string CanhBao { get; set; }
    }
    #endregion


    #region Co ban
    public class NgachLuongModel
    {
        public Guid Id { get; set; }
        public string? MaNgach { get; set; }
        public string? TenNgach { get; set; }
        public string? GhiChu { get; set; }
        public int? ThuTu { get; set; }
        public bool IsActived { get; set; }
    }
    public class BacLuongModel
    {
        public Guid Id { get; set; }

        public Guid? ChucVuId { get; set; }
        public string? TenChucVu { get; set; }

        public Guid? NgachLuongId { get; set; }
        public string? TenNgach { get; set; }

        public string? MaBacLuong { get; set; }
        public string? TenBacLuong { get; set; }

        public int BacLuong { get; set; }
        public decimal HeSoLuong { get; set; }
        public int SoThangXetNang { get; set; }

        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public int? ThuTu { get; set; }

        public string? GhiChu { get; set; }
        public bool IsActived { get; set; }
        public int? LoaiLuong { get; set; }
    }
    public class QuaTrinhLuongModel
    {
        public Guid Id { get; set; }
        public Guid NhanSuId { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public int BacLuong { get; set; }
        public decimal HeSoLuong { get; set; }
        public decimal? MucLuongCoSo { get; set; }
        public decimal? MucLuongApDung { get; set; }
        public Guid? CongThucLuongId { get; set; }
        public int? LoaiCongThuc { get; set; }
        public string? TenCongThuc { get; set; }
        public int LoaiDieuChinh { get; set; }
        public string? TenLoaiDieuChinh { get; set; }
        public string? LyDo { get; set; }
        public decimal? SoThangApDung { get; set; }
        public bool IsHienHanh { get; set; }
    }
    public class PayrollGradePopupVm
    {
        public Guid NhanSuId { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public double? BacLuong { get; set; }
        public decimal? HeSoLuong { get; set; }
        public Guid? ChucVuId { get; set; }
    }
    public class PayrollConfigModel
    {
        public Guid Id { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }

        public decimal? LuongCoSo { get; set; }
        public decimal? LuongToiThieuVung { get; set; }
        public decimal? SoNgayCongChuan { get; set; }

        public decimal? TyLeBhxhNld { get; set; }
        public decimal? TyLeBhytNld { get; set; }
        public decimal? TyLeBhtnNld { get; set; }

        public decimal? TyLeBhxhDv { get; set; }
        public decimal? TyLeBhytDv { get; set; }
        public decimal? TyLeBhtnDv { get; set; }
        public decimal? TyLeKpcdDv { get; set; }

        public decimal? HeSoOtNgayThuong { get; set; }
        public decimal? HeSoOtNgayNghi { get; set; }
        public decimal? HeSoOtNgayLe { get; set; }

        public decimal? GiamTruBanThan { get; set; }
        public decimal? GiamTruNguoiPhuThuoc { get; set; }

        public decimal? TyLeThuViec { get; set; }
        public decimal? ChuyenCanMacDinh { get; set; }

        public bool IsKhoa { get; set; }
        public string? GhiChu { get; set; }

        /// <summary>Có chi phụ cấp xăng xe cho kỳ này không (tháng có dự án mới chi). Mặc định true.</summary>
        public bool? ChiXangXe { get; set; }

        public int TotalRows { get; set; }
    }
    public class StoreResultModel
    {
        public bool Success { get; set; }
        public string? Message { get; set; }
        public Guid? Id { get; set; }
    }
    /// <summary>Một dòng trong màn hình chi lương tháng.</summary>
    public class ChiLuongModel
    {
        public Guid Id { get; set; }
        public Guid NhanSuId { get; set; }
        public Guid? TaiKhoanId { get; set; }
        public string MaNhanSu { get; set; } = string.Empty;
        public string HoTen { get; set; } = string.Empty;
        public string TenChucVu { get; set; } = string.Empty;
        public decimal NgayLamViec { get; set; }
        /// <summary>Thực lĩnh và phụ cấp, đúng con số trên bảng lương và phiếu lương.</summary>
        public decimal ThucLinh { get; set; }
        public decimal Thuong { get; set; }
        public decimal KhauTru { get; set; }
        public decimal TongChi { get; set; }
        /// <summary>Thực lĩnh tháng trước (nếu có) để phát hiện chênh lệch lớn.</summary>
        public decimal? ThangTruoc { get; set; }
        public string? NganHang { get; set; }
        public string? SoTaiKhoan { get; set; }
        public string? ChuTaiKhoan { get; set; }
        /// <summary>0/1: chưa chốt, 2: đã chốt, 3: đã chi.</summary>
        public int TrangThaiDuyet { get; set; }
        public DateTime? NgayChotLuong { get; set; }
        public string? NguoiChotLuong { get; set; }
        public string? GhiChu { get; set; }
        public bool ChuaXetLuong { get; set; }

        public DateTime? NgayTinh { get; set; }
        /// <summary>"system" là do hệ thống tự tính hàng tháng.</summary>
        public string? NguoiTinh { get; set; }

        // Các cột của bảng thanh toán lương, dùng khi xuất bộ lương tháng
        public string? BacLuongText { get; set; }
        public decimal HeSoLuong { get; set; }
        public decimal MucLuongCoSo { get; set; }
        public decimal ThanhTien { get; set; }
        public decimal TruBaoHiem { get; set; }
        public decimal SoNgayCongChuan { get; set; }
        public decimal PCComTrua { get; set; }
        public decimal PCXangXe { get; set; }
    }

    public class PayrollConfigFactorModel
    {
        public Guid Id { get; set; }
        public Guid CauHinhLuongId { get; set; }
        public string? MaHeSo { get; set; }
        public string? TenHeSo { get; set; }
        public string? NhomHeSo { get; set; }
        public decimal? GiaTri { get; set; }
        public int? ThuTu { get; set; }
        public string? GhiChu { get; set; }
    }
    // Lương theo công thức mẫu (sp_HR_LuongMau_DanhSach, 30/11/2026): người áp công thức + khoản thêm giờ/tạm ứng DA của tháng
    // sp_HR_LuongKhoan_TuPhatSinh (01/12/2026): số dòng lương khoán CTV vừa tự phát sinh
    public class LuongKhoanPhatSinhModel
    {
        public int SoDong { get; set; }
    }

    public class LuongMauDongModel
    {
        public Guid NhanSuId { get; set; }
        public decimal KhoanKhac { get; set; }      // HR_PHUCAP_KY.SoTien = K + N (khoản khác ± của tháng)
        public decimal ThemGio { get; set; }        // K Thêm giờ / Mừng SN (phần nằm trong KhoanKhac)
        public decimal TamUngLuong { get; set; }    // P Tạm ứng lương (không nằm trong KhoanKhac)
    }

    public class PayrollMonthModel
    {
        public Guid Id { get; set; }
        public Guid NhanSuId { get; set; }

        public Guid? QuaTrinhBacLuongId { get; set; }
        public Guid? ChucVuId { get; set; }
        public Guid? ThangBangLuongVTVLId { get; set; }

        public long STT { get; set; }
        public int ThuTu { get; set; }

        public string MaNhanSu { get; set; } = string.Empty;
        public string HoTen { get; set; } = string.Empty;

        public string TenChucVu { get; set; } = string.Empty;

        public string MaVTVL { get; set; } = string.Empty;
        public string TenVTVL { get; set; } = string.Empty;

        // Giữ tương thích code cũ
        public string VTVL { get; set; } = string.Empty;

        public int Nam { get; set; }
        public int Thang { get; set; }

        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }

        public decimal MucLuongCoSo { get; set; }

        public decimal TyLeBaoHiem { get; set; }
        public string TyLeBaoHiemText { get; set; } = string.Empty;

        public int? BacLuong { get; set; }
        public int? BacSo { get; set; }
        public int? TongBac { get; set; }

        public string BacLuongText { get; set; } = string.Empty;

        public decimal HeSoLuong { get; set; }

        public decimal MucLuongApDung { get; set; }

        /// <summary>
        /// Ví dụ:
        /// 2/9 x 1,18 x 4,960,000
        /// </summary>
        public string BacDongXLmin { get; set; } = string.Empty;

        public decimal ThanhTien { get; set; }

        public decimal TruBaoHiem { get; set; }

        public decimal NgayLamViec { get; set; }

        public decimal SoNgayCongThucTe { get; set; }
        public decimal SoNgayCongChuan { get; set; }

        public decimal SoNgayDieuChinh { get; set; }
        public decimal SoNgayLamViecNhanSu { get; set; }
        public decimal SoNgayLamViecQuyDinh { get; set; }

        public int? SoThangLamViec { get; set; }

        public decimal PCComTrua { get; set; }
        public decimal PC { get; set; }

        public decimal LuongTinhLuong { get; set; }
        public decimal TongThuNhap { get; set; }
        public decimal ThucLinh { get; set; }

        public decimal LuongCanBanThucLanhVaPhuCap { get; set; }

        public int? TrangThaiDuyet { get; set; }

        public string GhiChu { get; set; } = string.Empty;

        public bool ChuaXetLuong { get; set; }

        /* Lớp điều chỉnh có đánh dấu: cờ cho biết dòng đã bị sửa tay khác số tính theo nguyên tắc */
        public bool IsDieuChinh { get; set; }
        public int SoChiTieuDieuChinh { get; set; }
        public string DieuChinhJson { get; set; } = string.Empty;
    }

    /* ==== Điều chỉnh có đánh dấu / phục hồi số liệu lương ==== */
    public class PostLuongDieuChinhItem
    {
        public string TenChiTieu { get; set; } = string.Empty;
        public decimal GiaTriGoc { get; set; }
        public decimal GiaTriDieuChinh { get; set; }
    }
    public class PostLuongDieuChinhRequest
    {
        public Guid NhanSuId { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }
        public string LyDo { get; set; } = string.Empty;
        public List<PostLuongDieuChinhItem> Items { get; set; } = new List<PostLuongDieuChinhItem>();
        public List<string> Restores { get; set; } = new List<string>();
    }
    public class PostLuongPhucHoiRequest
    {
        public Guid NhanSuId { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }
        public string TenChiTieu { get; set; } = string.Empty;
    }

    public class PayrollAllowanceModel
    {
        public Guid Id { get; set; }
        public string MaPhuCap { get; set; }
        public string TenPhuCap { get; set; }
        public int LoaiPhuCap { get; set; }
        public string GhiChu { get; set; }
        public int? ThuTu { get; set; }
        public bool IsActived { get; set; }
    }
    public class PayrollAllowanceRateModel
    {
        public Guid Id { get; set; }
        public Guid PhuCapId { get; set; }

        public int KieuTinh { get; set; }
        public string KieuTinhText => KieuTinh == 1 ? "Theo thâm niên" : "Theo chức vụ";

        public int? TuThang { get; set; }
        public int? DenThang { get; set; }

        public Guid? ChucVuId { get; set; }
        public string TenChucVu { get; set; }

        public int DonViTinh { get; set; }

        public decimal SoTien { get; set; }
        public decimal? TyLe { get; set; }

        public bool IsTinhTheoNgayCong { get; set; }

        public string GhiChu { get; set; }
        public int? ThuTu { get; set; }

        public bool IsActived { get; set; }
    }
    #endregion

    /// <summary>Kế toán lương một tháng: bút toán, phiếu chi liên quan, đối chiếu.</summary>
    public class KeToanLuongModel
    {
        public int Nam { get; set; }
        public int Thang { get; set; }
        public int SoNguoi { get; set; }
        public int SoDaChot { get; set; }
        public int SoDaChi { get; set; }
        /// <summary>Lương và phụ cấp trước khi trừ bảo hiểm</summary>
        public decimal QuyLuong { get; set; }
        /// <summary>KPI dự án, tăng ca đã duyệt, thưởng</summary>
        public decimal KpiTangCaThuong { get; set; }
        public decimal BaoHiemNguoiLaoDong { get; set; }
        public decimal BaoHiemCongTy { get; set; }
        public decimal KhauTru { get; set; }
        public decimal PhaiTra { get; set; }
        public decimal DaTra { get; set; }
        public decimal ConPhaiTra => PhaiTra - DaTra;
        public decimal PhaiNopBaoHiem => BaoHiemNguoiLaoDong + BaoHiemCongTy;
        public decimal DaNopBaoHiem { get; set; }
        public decimal CongTacVien { get; set; }
        public decimal DaChiCongTacVien { get; set; }
        /// <summary>Toàn bộ chi phí nhân sự của tháng</summary>
        public decimal TongChiPhi => QuyLuong + KpiTangCaThuong + BaoHiemCongTy + CongTacVien;
        /// <summary>Phần chi phí thuộc dự án, theo giờ công ghi nhận (%)</summary>
        public decimal TyLeDuAn { get; set; }
        public bool CoPhieuLuong { get; set; }
        public int SoDaChiChuaCoPhieu { get; set; }
        public List<ButToanLuongModel> ButToan { get; set; } = new();
        public List<PhieuLuongModel> Phieu { get; set; } = new();
        public List<KiemTraLuongModel> KiemTra { get; set; } = new();
    }

    public class ButToanLuongModel
    {
        public string DienGiai { get; set; } = string.Empty;
        public string No { get; set; } = string.Empty;
        public string TenNo { get; set; } = string.Empty;
        public string Co { get; set; } = string.Empty;
        public string TenCo { get; set; } = string.Empty;
        public decimal SoTien { get; set; }
        /// <summary>Đã nằm trong định khoản của phiếu chi, sổ kế toán không cộng lần nữa</summary>
        public bool TuPhieuChi { get; set; }
    }

    public class PhieuLuongModel
    {
        public Guid Id { get; set; }
        public string SoPhieu { get; set; } = string.Empty;
        public string NoiDung { get; set; } = string.Empty;
        public DateTime Ngay { get; set; }
        public decimal SoTien { get; set; }
        public bool DaDuyet { get; set; }
        public int SoNguoi { get; set; }
    }

    /// <summary>Số liệu bổ sung cho trang Tổng quan nhân sự</summary>
    public class TongQuanNhanSuModel
    {
        /// <summary>Đang có lương tháng hoặc hợp đồng lao động nhưng chưa có mã số BHXH</summary>
        public List<Guid> ThieuBaoHiem { get; set; } = new();
        /// <summary>Kỳ lương dùng làm chi phí kế hoạch, trống khi không được xem lương</summary>
        public string Ky { get; set; } = "";
        public List<ChiPhiKeHoachNhanSuModel> ChiPhi { get; set; } = new();
    }

    public class ChiPhiKeHoachNhanSuModel
    {
        public Guid NhanSuId { get; set; }
        /// <summary>Lương, phụ cấp, bảo hiểm công ty và thưởng của tháng</summary>
        public decimal TongChiPhi { get; set; }
        /// <summary>Thưởng và KPI dự án của tháng</summary>
        public decimal Thuong { get; set; }
    }

    public class KiemTraLuongModel
    {
        /// <summary>bad, warn, ok</summary>
        public string MucDo { get; set; } = "warn";
        public string NoiDung { get; set; } = string.Empty;
        /// <summary>LUONG, BH, CTV: có thể lập phiếu ngay</summary>
        public string? Lap { get; set; }
    }

    /// <summary>Đánh giá hiệu suất một người trong một tháng. Không chứa tiền lương.</summary>
    public class DanhGiaHieuSuatModel
    {
        public Guid? TaiKhoanId { get; set; }
        public Guid? NhanSuId { get; set; }
        public string HoTen { get; set; } = string.Empty;
        public string PhongBan { get; set; } = string.Empty;
        /// <summary>Phần trăm từng tiêu chí, trống khi tháng đó không có dữ liệu để chấm</summary>
        public double? ChuyenCan { get; set; }
        public double? GioCong { get; set; }
        public double? DungHan { get; set; }
        public double? ChatLuong { get; set; }
        public double? Diem { get; set; }
        /// <summary>A từ 90, B từ 75, C từ 60, D dưới 60; trống khi chưa đủ dữ liệu</summary>
        public string Hang { get; set; } = string.Empty;
        public double? DiemTruoc { get; set; }
        public double NgayCong { get; set; }
        public double NgayChuan { get; set; }
        public double NgayPhep { get; set; }
        public double SoGio { get; set; }
        public int SoLanTre { get; set; }
        public int ThieuGioRa { get; set; }
        public int ViecXong { get; set; }
        public int ViecTre { get; set; }
        public int ViecLoi { get; set; }
        public int ViecDangLam { get; set; }
        public int DonChoDuyet { get; set; }
        /// <summary>Ngày công trên bảng lương, trống khi chưa tính lương hoặc người xem không có quyền</summary>
        public double? NgayBangLuong { get; set; }
        public double? LechCong => NgayBangLuong.HasValue ? Math.Round(NgayBangLuong.Value - NgayCong - NgayPhep, 1) : null;
        public List<string> NhanXet { get; set; } = new();
        /// <summary>Điểm cần xử lý trước khi chốt lương</summary>
        public List<string> CanXuLy { get; set; } = new();
    }
}
