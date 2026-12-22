using MODELS.BASE;

namespace MODELS.TAICHINH.QUANLYCHI.Dtos
{
    public class MODELQuanLyChi : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }
        public string? DuAn { get; set; }

        public int? PhuongThucThanhToan { get; set; }
        public string? PhuongThucThanhToanText { get; set; }

        public string? SoPhieu { get; set; }
        public Guid? NguoiNhanTienId { get; set; }
        public string? NguoiNhanTienText { get; set; }
        public Guid? ChungTuId { get; set; }
        public string? ChungTuText { get; set; }
        public DateTime? NgayChungTu { get; set; }
        public decimal? TongTien { get; set; }
        public Guid? PhanLoaiThuChiId { get; set; }
        public string? PhanLoaiThuChiText { get; set; }
        public Guid? TaiKhoanChuyenId { get; set; }
        public string? TaiKhoanChuyenText { get; set; }
        public Guid? NguoiDuyetId { get; set; }
        public string? NguoiDuyetText { get; set; }
        public string? NoiDungChi { get; set; }
        public string? MoTaChiTiet { get; set; }
        public string? SoTienBangChu { get; set; }
        public bool? IsHoaDonVAT { get; set; }
        public bool IsDuyet { get; set; } = false;
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem { get; set; } = false;
        /// <summary>
        /// 1 - Chứng từ, 2 - Tạm ứng, 3 - Thanh toán tạm ứng, 4 - Đề nghị thanh toán
        /// </summary>
        public int? LoaiPhieuThuId { get; set; }

        #region MỚI - PHIẾU CHI
        /// <summary>
        /// 1 - Thực chi, 2 - Tạm ứng, 3 - Thanh toán tạm ứng
        /// </summary>
        public int? LoaiPhieuChiId { get; set; } = 1;
        public string? LoaiPhieuChiText { get; set; }
        public string? SoHopDong { get; set; }
        public Guid? HangMucChiPhiId { get; set; }
        public string? HangMucChiPhiText { get; set; }
        /// <summary>
        /// 1: Chi phí dự án, 2: Chi phí quản lý, 3: Quỹ công ty...
        /// </summary>
        public int? NguonChiId { get; set; }
        public string? NguonChiText { get; set; }
        public double? TongTienTruocThue { get; set; }
        public double? TienThueVAT { get; set; }
        public bool? IsDraft { get; set; } = false;
        #endregion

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

        // Không dùng
        public decimal? ThanhToanTienMat { get; set; }
        public decimal? ThanhToanChuyenKhoan { get; set; }
        public string? LyDo { get; set; }
        public Guid? LyDoId { get; set; }
        public string? LyDo1 { get; set; }
    }

    /// <summary>Nhóm cảnh báo trên header: biến động thu chi, lương chưa chi, hạn hợp đồng, hạn xe…</summary>
    public class MODELCanhBaoTheoDoi
    {
        public string Ma { get; set; } = string.Empty;
        public string TenGoi { get; set; } = string.Empty;
        /// <summary>danger | warning | info</summary>
        public string MucDo { get; set; } = "info";
        public int SoLuong { get; set; }
        /// <summary>Link đến chức năng, do FE gán theo Ma.</summary>
        public string? Url { get; set; }
        public List<MODELCanhBaoTheoDoiChiTiet> ChiTiet { get; set; } = new();
    }

    public class MODELCanhBaoTheoDoiChiTiet
    {
        public string Khoa { get; set; } = string.Empty;
        public string TieuDe { get; set; } = string.Empty;
        public string? MoTa { get; set; }
        public decimal? SoTien { get; set; }
        public DateTime? ThoiDiem { get; set; }
    }

    /// <summary>Báo cáo chi phí – lợi nhuận: tổng hợp kỳ, từng dự án, từng tháng, nhóm chi.</summary>
    public class MODELBaoCaoLoiNhuan
    {
        public DateTime TuNgay { get; set; }
        public DateTime DenNgay { get; set; }
        /// <summary>PHIEUCHI: theo phiếu chi đã duyệt · DENGHI: theo tạm ứng, hoàn ứng, đề nghị thanh toán đã chi</summary>
        public string Nguon { get; set; } = "PHIEUCHI";

        public decimal DoanhThu { get; set; }
        public decimal ChiDuAn { get; set; }
        public decimal NhanCongDuAn { get; set; }
        public decimal ChiChung { get; set; }
        /// <summary>Quỹ lương không gắn được với giờ làm dự án nào</summary>
        public decimal NhanCongChung { get; set; }
        public decimal TongChiPhi => ChiDuAn + NhanCongDuAn + ChiChung + NhanCongChung;
        public decimal LoiNhuan => DoanhThu - TongChiPhi;
        public decimal? BienLoiNhuan => DoanhThu > 0 ? Math.Round(LoiNhuan / DoanhThu * 100, 1) : null;

        public decimal DoanhThuKyTruoc { get; set; }
        public decimal ChiPhiKyTruoc { get; set; }
        public decimal LoiNhuanKyTruoc => DoanhThuKyTruoc - ChiPhiKyTruoc;

        public decimal PhaiThu { get; set; }
        public decimal PhaiThuQuaHan { get; set; }
        public decimal TamUngChuaQuyetToan { get; set; }
        /// <summary>Phiếu chi lương: đã nằm trong quỹ lương nên không cộng lần nữa</summary>
        public decimal LuongChiQuaPhieu { get; set; }
        public double GioChuaCoDonGia { get; set; }

        public List<MODELLoiNhuanDuAn> DuAn { get; set; } = new();
        public List<MODELLoiNhuanThang> Thang { get; set; } = new();
        public List<MODELChiPhiNhom> NhomChi { get; set; } = new();
    }

    public class MODELLoiNhuanDuAn
    {
        public Guid DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public string? ChuDauTu { get; set; }
        public double TienDo { get; set; }
        public DateTime? HanThu { get; set; }
        public decimal GiaTriHD { get; set; }
        public decimal NganSach { get; set; }
        public decimal DaThu { get; set; }
        public decimal ThuTrongKy { get; set; }
        public decimal ChiTrucTiep { get; set; }
        public decimal NhanCong { get; set; }
        public double GioCong { get; set; }
        public int SoNguoi { get; set; }
        public int SoNguoiQuyDoi { get; set; }
        public decimal ChiTrongKy { get; set; }
        /// <summary>Cách tính còn lại của chi trực tiếp, để đối chiếu hai sổ</summary>
        public decimal ChiDoiChieu { get; set; }
        public decimal TongChiPhi => ChiTrucTiep + NhanCong;
        public decimal LoiNhuan => DaThu - TongChiPhi;
        public decimal LoiNhuanTrongKy => ThuTrongKy - ChiTrongKy;
        /// <summary>Ước chi phí khi xong: theo tiến độ, chưa đủ tiến độ thì lấy ngân sách</summary>
        public decimal ChiPhiDuBao => TienDo >= 100 ? TongChiPhi
            : TienDo >= 10 ? Math.Round(TongChiPhi / (decimal)TienDo * 100) : Math.Max(NganSach, TongChiPhi);
        public decimal? LoiNhuanDuBao => GiaTriHD > 0 ? GiaTriHD - ChiPhiDuBao : null;
        public decimal? BienDuBao => GiaTriHD > 0 ? Math.Round((GiaTriHD - ChiPhiDuBao) / GiaTriHD * 100, 1) : null;
        public decimal? TyLeNganSach => NganSach > 0 ? Math.Round(TongChiPhi / NganSach * 100, 1) : null;
        public decimal PhaiThu => Math.Max(0, GiaTriHD - DaThu);
        public int SoNgayQuaHan { get; set; }

        public string MucDo =>
            GiaTriHD > 0 && TongChiPhi > GiaTriHD ? "LO"
            : NganSach > 0 && TongChiPhi > NganSach ? "VUOT"
            : GiaTriHD > 0 && ChiPhiDuBao > GiaTriHD ? "DUBAOLO"
            : NganSach > 0 && TongChiPhi >= NganSach * 0.8m ? "SAPVUOT"
            : GiaTriHD > 0 && TienDo - (double)(DaThu / GiaTriHD * 100) >= 30 ? "THUCHAM"
            : GiaTriHD <= 0 ? "KHONGHD" : "TOT";
    }

    public class MODELLoiNhuanThang
    {
        public int Nam { get; set; }
        public int Thang { get; set; }
        public decimal DoanhThu { get; set; }
        public decimal ChiDuAn { get; set; }
        public decimal ChiChung { get; set; }
        public decimal NhanCong { get; set; }
        public decimal TongChiPhi => ChiDuAn + ChiChung + NhanCong;
        public decimal LoiNhuan => DoanhThu - TongChiPhi;
        public decimal LuyKe { get; set; }
    }

    public class MODELChiPhiNhom
    {
        public string TenNhom { get; set; } = string.Empty;
        public decimal SoTien { get; set; }
        public decimal KyTruoc { get; set; }
    }

    public class MODELNganSachDuAn
    {
        public decimal NganSach { get; set; }
        public decimal DaChi { get; set; }
        public decimal ChoDuyet { get; set; }
        public decimal NhanCong { get; set; }
        public decimal ConLai => NganSach - DaChi - ChoDuyet - NhanCong;
    }

    /// <summary>Một nhận định tự động: số liệu nói gì và nên làm gì</summary>
    public class MODELNhanDinh
    {
        /// <summary>TAICHINH, DUAN, NHANSU, CONGVIEC, PHEDUYET, KHACHHANG</summary>
        public string Nhom { get; set; } = string.Empty;
        /// <summary>bad, warn, ok, info</summary>
        public string MucDo { get; set; } = "info";
        public string TieuDe { get; set; } = string.Empty;
        public string? MoTa { get; set; }
        public string? LienKet { get; set; }
    }

    public class MODELDiem
    {
        public string Ten { get; set; } = string.Empty;
        public string? Phu { get; set; }
        public decimal GiaTri { get; set; }
        public decimal GiaTri2 { get; set; }
        public double TyLe { get; set; }
        public int So { get; set; }
        public int So2 { get; set; }
    }

    public class MODELBaoCaoThongMinh
    {
        public List<MODELNhanDinh> NhanDinh { get; set; } = new();
        /// <summary>Doanh thu (GiaTri), chi phí (GiaTri2) đã có và dự báo (So = 1)</summary>
        public List<MODELDiem> DuBao { get; set; } = new();
        /// <summary>Quỹ lương phòng ban: kỳ này, kỳ trước, số người</summary>
        public List<MODELDiem> LuongPhongBan { get; set; } = new();
        /// <summary>Người có lương lệch nhiều so với tháng trước</summary>
        public List<MODELDiem> LuongBatThuong { get; set; } = new();
        public string? KyLuong { get; set; }
        /// <summary>Người đang giữ phiếu chờ duyệt: số phiếu (So), ngày chờ lâu nhất (So2), tổng tiền</summary>
        public List<MODELDiem> PheDuyet { get; set; } = new();
        /// <summary>Tải việc từng người: đang làm (So), quá hạn (So2), tỷ lệ đúng hạn 90 ngày</summary>
        public List<MODELDiem> TaiViec { get; set; } = new();
        public List<string> Khoi { get; set; } = new();
    }

    public class MODELSoKeToan
    {
        public List<MODELDongTaiKhoan> TaiKhoan { get; set; } = new();
        public decimal TongNo { get; set; }
        public decimal TongCo { get; set; }
        /// <summary>Phiếu đã duyệt trong kỳ chưa định khoản, hoặc định khoản lệch số tiền</summary>
        public List<MODELPhieuLech> PhieuLech { get; set; } = new();
        public List<MODELLoiNhuanThang> Quy { get; set; } = new();
        public decimal ThueVatDauVao { get; set; }
        public int SoPhieu { get; set; }
        /// <summary>Các tháng có bút toán lương trong sổ</summary>
        public List<string> KyLuong { get; set; } = new();
    }

    public class MODELDongTaiKhoan
    {
        public string Ma { get; set; } = string.Empty;
        public string Ten { get; set; } = string.Empty;
        public decimal No { get; set; }
        public decimal Co { get; set; }
        public int SoDong { get; set; }
    }

    public class MODELPhieuLech
    {
        public Guid Id { get; set; }
        public string Loai { get; set; } = string.Empty;
        public string? SoPhieu { get; set; }
        public DateTime Ngay { get; set; }
        public string? NoiDung { get; set; }
        public decimal SoTien { get; set; }
        public decimal DinhKhoan { get; set; }
    }

    /// <summary>Khách hàng (chủ đầu tư) nhìn theo dự án</summary>
    public class MODELKhachHang
    {
        public Guid? Id { get; set; }
        public string Ten { get; set; } = string.Empty;
        public string? LienHe { get; set; }
        public string? DienThoai { get; set; }
        public string? Email { get; set; }
        public int SoDuAn { get; set; }
        public int DangLam { get; set; }
        public decimal GiaTriHD { get; set; }
        public decimal DaThu { get; set; }
        public decimal PhaiThu { get; set; }
        public decimal QuaHan { get; set; }
        public decimal LoiNhuan { get; set; }
        public int YeuCauMo { get; set; }
        public int YeuCauTre { get; set; }
        public double? NgayXuLyTB { get; set; }
        public DateTime? TiepXucCuoi { get; set; }
        public int? SoNgayImLang { get; set; }
        public DateTime? HetBaoHanh { get; set; }
        /// <summary>A, B, C theo tỷ trọng giá trị hợp đồng (80/15/5)</summary>
        public string Hang { get; set; } = "C";
        /// <summary>CONGNO, YEUCAU, IMLANG, BAOHANH</summary>
        public List<string> ChuY { get; set; } = new();
        public List<MODELKhachHangDuAn> DuAn { get; set; } = new();
        public List<MODELKhachHangHoatDong> HoatDong { get; set; } = new();
    }

    public class MODELKhachHangDuAn
    {
        public Guid Id { get; set; }
        public string? Ten { get; set; }
        public double TienDo { get; set; }
        public decimal GiaTriHD { get; set; }
        public decimal DaThu { get; set; }
        public DateTime? BaoHanhDen { get; set; }
    }

    public class MODELKhachHangHoatDong
    {
        public DateTime Ngay { get; set; }
        public string Loai { get; set; } = string.Empty;
        public string? NoiDung { get; set; }
    }

    /// <summary>Sức khoẻ doanh nghiệp: điểm từng mặt, chỉ số chính, cảnh báo</summary>
    /// <summary>Định mức theo quy chế tài chính của một loại hợp đồng, tính trên doanh thu cơ sở (DTCS)</summary>
    public class MODELQuyCheTaiChinh
    {
        public string Ma { get; set; } = "";
        public string Ten { get; set; } = "";
        public decimal NhanSu { get; set; }
        public decimal TrucTiepChuan { get; set; }
        public decimal TrucTiepTran { get; set; }
        public decimal KinhDoanhChuan { get; set; } = 10;
        public decimal KinhDoanhTran { get; set; } = 12;
        public decimal ChungChuan { get; set; } = 10;
        public decimal ChungTran { get; set; } = 12;
        public List<MODELDauViec> DauViec { get; set; } = new();
        public string TrucTiepGom { get; set; } = "";
        /// <summary>% hoa hồng tham chiếu trên giá trị hợp đồng</summary>
        public decimal HoaHongTu { get; set; } = 25;
        public decimal HoaHongDen { get; set; } = 30;
        /// <summary>Đầu việc vượt quá bao nhiêu % so với chuẩn thì phải giải trình</summary>
        public decimal VuotGiaiTrinh { get; set; } = 20;
        /// <summary>MACDINH, LOAI (theo DM_LOAIHOPDONG), DUAN (riêng dự án)</summary>
        public string Nguon { get; set; } = "MACDINH";
    }

    public class MODELDauViec
    {
        public string Ten { get; set; } = "";
        /// <summary>% quỹ nhân sự</summary>
        public decimal TyLe { get; set; }
        /// <summary>% quỹ dự kiến của dự án, để trống là bằng chuẩn</summary>
        public decimal? DuKien { get; set; }
    }

    /// <summary>Cấu hình theo loại hợp đồng và riêng từng dự án: định mức, quy trình, hồ sơ</summary>
    public class MODELCauHinhHopDong
    {
        public bool Sua { get; set; }
        public List<MODELCauHinhLoai> Loai { get; set; } = new();
        public List<MODELQuyCheTaiChinh> MacDinh { get; set; } = new();
        /// <summary>Nguồn quy trình có thể chọn: L:mã loại chung hoặc M:id mẫu</summary>
        public List<MODELMaTen> QuyTrinh { get; set; } = new();
        public List<MODELMaTen> HoSo { get; set; } = new();
        public MODELCauHinhDuAn? DuAn { get; set; }
    }

    public class MODELMaTen
    {
        public string Ma { get; set; } = "";
        public string Ten { get; set; } = "";
    }

    public class MODELCauHinhLoai
    {
        public Guid Id { get; set; }
        public string? Ma { get; set; }
        public string Ten { get; set; } = "";
        public int SoDuAn { get; set; }
        /// <summary>Định mức đang dùng: riêng của loại hoặc mặc định nhận theo tên; trống là chưa có</summary>
        public MODELQuyCheTaiChinh? QuyChe { get; set; }
        public string? QuyTrinh { get; set; }
        public List<string> HoSo { get; set; } = new();
    }

    public class MODELCauHinhDuAn
    {
        public Guid DuAnId { get; set; }
        public string? TenDuAn { get; set; }
        public Guid? LoaiHopDongId { get; set; }
        public string? LoaiDuAn { get; set; }
        public decimal DTCS { get; set; }
        /// <summary>Định mức đang áp dụng cho dự án</summary>
        public MODELQuyCheTaiChinh? QuyChe { get; set; }
        /// <summary>Định mức theo loại hợp đồng, để so và quay về</summary>
        public MODELQuyCheTaiChinh? TheoLoai { get; set; }
    }

    public class LuuCauHinhRequest
    {
        /// <summary>Một trong hai: cấu hình của loại hợp đồng hoặc riêng dự án</summary>
        public Guid? LoaiHopDongId { get; set; }
        public Guid? DuAnId { get; set; }
        /// <summary>Đổi loại hợp đồng của dự án</summary>
        public Guid? LoaiCuaDuAn { get; set; }
        /// <summary>Bỏ phần chỉnh riêng, quay về mức trên</summary>
        public bool VeMacDinh { get; set; }
        public MODELQuyCheTaiChinh? QuyChe { get; set; }
        public string? QuyTrinh { get; set; }
        public List<string>? HoSo { get; set; }
    }

    public class MODELNhomPhuongAn
    {
        /// <summary>NHANSU, TRUCTIEP, KINHDOANH, CHUNG, THUE</summary>
        public string Ma { get; set; } = "";
        public string Ten { get; set; } = "";
        public decimal? Chuan { get; set; }
        public decimal? Tran { get; set; }
        public decimal KeHoach { get; set; }
        public decimal? ThucTe { get; set; }
        /// <summary>ok, warn (vượt chuẩn), bad (vượt trần)</summary>
        public string MucDo { get; set; } = "ok";
    }

    public class MODELPhuongAnHopDong
    {
        public Guid DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string TenDuAn { get; set; } = "";
        public string? ChuDauTu { get; set; }
        public string? SoHopDong { get; set; }
        public double TienDo { get; set; }
        public string? MaLoai { get; set; }
        public string Loai { get; set; } = "";
        public Guid? LoaiHopDongId { get; set; }
        /// <summary>Định mức lấy từ đâu: MACDINH, LOAI, DUAN</summary>
        public string? NguonQuyChe { get; set; }
        /// <summary>Giá trị hợp đồng trước VAT</summary>
        public decimal GiaTri { get; set; }
        public decimal HoaHong { get; set; }
        public decimal DTCS => GiaTri - HoaHong;
        public bool CoKeHoach { get; set; }
        public decimal? DaThu { get; set; }
        public List<MODELNhomPhuongAn> Nhom { get; set; } = new();
        public decimal LaiKeHoach => DTCS - Nhom.Sum(x => x.KeHoach);
        public decimal? LaiThucTe => Nhom.Any(x => x.ThucTe.HasValue) ? DTCS - Nhom.Sum(x => x.ThucTe ?? 0) : null;
        /// <summary>bad, warn, ok, thieu (chưa có kế hoạch), khong (loại chưa có định mức)</summary>
        public string MucDo { get; set; } = "ok";
        public List<string> NhanXet { get; set; } = new();
    }

    public class MODELPhuongAnTongHop
    {
        public List<MODELQuyCheTaiChinh> QuyChe { get; set; } = new();
        /// <summary>Thứ tự xét và mẫu chữ để xếp một khoản vào đúng một nhóm</summary>
        public List<string[]> Mau { get; set; } = new();
        public List<MODELPhuongAnHopDong> HopDong { get; set; } = new();
    }

    public class MODELChiPhiTongHop
    {
        public List<MODELLoiNhuanDuAn> DuAn { get; set; } = new();
        public double GioChuaCoDonGia { get; set; }
        public decimal NhanCongChung { get; set; }
    }

    /// <summary>Chi phí dự án bản công khai, chỉ để xem; không có hợp đồng, thu, lợi nhuận, lương</summary>
    public class MODELChiPhiCongKhai
    {
        public Guid DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public string? ChuDauTu { get; set; }
        public double TienDo { get; set; }
        public decimal NganSach { get; set; }
        public decimal KhoanChi { get; set; }
        /// <summary>Trống khi quá ít người tham gia</summary>
        public decimal? NhanCong { get; set; }
        public double GioCong { get; set; }
        public int SoNguoi { get; set; }
        public DateTime? CapNhat { get; set; }
        public decimal TongChiPhi => KhoanChi + (NhanCong ?? 0);
        public decimal? TyLe => NganSach > 0 ? Math.Round(TongChiPhi / NganSach * 100, 1) : null;
        public string MucDo => NganSach <= 0 ? "KHONGNS" : TongChiPhi > NganSach ? "VUOT" : TongChiPhi >= NganSach * 0.8m ? "SAPVUOT" : "TOT";
        public List<MODELChiCongKhai> Nhom { get; set; } = new();
        public List<MODELChiCongKhai> Thang { get; set; } = new();
    }

    public class MODELChiCongKhai
    {
        public string Ten { get; set; } = "";
        public int SoKhoan { get; set; }
        public decimal SoTien { get; set; }
    }

    /// <summary>Chi phí một dự án kèm chứng minh từng khoản</summary>
    public class MODELChiPhiDuAn
    {
        public Guid DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public bool XemLuong { get; set; }
        public MODELLoiNhuanDuAn? Tong { get; set; }
        public List<MODELNhanCongDong> NhanCongDong { get; set; } = new();
        public List<MODELChiDong> ChiDong { get; set; } = new();
        public List<MODELChiDong> ThuDong { get; set; } = new();
        public List<string> GhiChu { get; set; } = new();
    }

    public class MODELNhanCongDong
    {
        public Guid NhanSuId { get; set; }
        public string Ten { get; set; } = "";
        public int Nam { get; set; }
        public int Thang { get; set; }
        /// <summary>Giờ làm dự án này trong tháng</summary>
        public double Gio { get; set; }
        /// <summary>Giờ ghi nhận ở mọi dự án trong tháng</summary>
        public double TongGioThang { get; set; }
        public double GioCongThang { get; set; }
        public decimal LuongThang { get; set; }
        public double MauSo { get; set; }
        public decimal DonGia { get; set; }
        public decimal ThanhTien { get; set; }
        public bool HuongLuong { get; set; }
        /// <summary>BANGLUONG, BINHQUAN, HOSO, KHONG</summary>
        public string Nguon { get; set; } = "";
        public string GhiChu { get; set; } = "";
        public List<MODELViecGio> ViecGio { get; set; } = new();
    }

    public class MODELViecGio
    {
        public Guid CongViecId { get; set; }
        public string? Ten { get; set; }
        public double Gio { get; set; }
    }

    public class MODELChiDong
    {
        public Guid DuAnId { get; set; }
        /// <summary>Loại phiếu chi: 1 chi, 2 tạm ứng, 3 quyết toán</summary>
        public int Loai { get; set; }
        public string Nguon { get; set; } = "";
        public string? So { get; set; }
        public DateTime? Ngay { get; set; }
        public string? NoiDung { get; set; }
        public string? Nhom { get; set; }
        public decimal SoTien { get; set; }
        public bool Tinh { get; set; }
        /// <summary>Vì sao tính hoặc không tính</summary>
        public string LyDo { get; set; } = "";
    }

    /// <summary>Một trang trong sổ theo dõi công ty, cột giữ đúng thứ tự bảng đang dùng</summary>
    public class MODELTrangSo
    {
        public string Ma { get; set; } = "";
        public string Ten { get; set; } = "";
        public string? GhiChu { get; set; }
        public List<MODELCotSo> Cot { get; set; } = new();
        public List<MODELDongSo> Dong { get; set; } = new();
        public int TongDong { get; set; }
    }

    public class MODELCotSo
    {
        public string Ten { get; set; } = "";
        /// <summary>chu, so, tien, ngay, pt</summary>
        public string Kieu { get; set; } = "chu";
        public int Rong { get; set; } = 120;
    }

    public class MODELDongSo
    {
        public List<object?> O { get; set; } = new();
        /// <summary>Dòng nhóm hoặc dòng cộng</summary>
        public bool Dam { get; set; }
        public string? MucDo { get; set; }
    }

    public class MODELSucKhoe
    {
        public DateTime Luc { get; set; } = DateTime.Now;
        public int? Diem { get; set; }
        public string KetLuan { get; set; } = string.Empty;
        public List<MODELMatSucKhoe> Mat { get; set; } = new();
        public List<MODELChiSo> ChiSo { get; set; } = new();
        public List<MODELNhanDinh> CanhBao { get; set; } = new();
        public List<MODELTonKho> TonKho { get; set; } = new();
        public List<MODELDiem> HieuSuat { get; set; } = new();
    }

    public class MODELMatSucKhoe
    {
        public string Ma { get; set; } = string.Empty;
        public string Ten { get; set; } = string.Empty;
        public int Diem { get; set; }
        /// <summary>ok từ 70, warn từ 45, bad dưới 45</summary>
        public string MucDo => Diem >= 70 ? "ok" : Diem >= 45 ? "warn" : "bad";
        public string GiaiThich { get; set; } = string.Empty;
        public string? LienKet { get; set; }
    }

    public class MODELChiSo
    {
        public string Ma { get; set; } = string.Empty;
        public string Ten { get; set; } = string.Empty;
        public decimal GiaTri { get; set; }
        /// <summary>tien, phantram, so</summary>
        public string Kieu { get; set; } = "tien";
        public decimal? SoSanh { get; set; }
        public string? SoSanhVoi { get; set; }
        public bool TangLaTot { get; set; } = true;
        public List<decimal> Chuoi { get; set; } = new();
        public List<string> Nhan { get; set; } = new();
        public string? LienKet { get; set; }
    }

    public class MODELTonKho
    {
        public string Ten { get; set; } = string.Empty;
        public int SoLuong { get; set; }
        public decimal GiaTri { get; set; }
        public int NgayTon { get; set; }
        /// <summary>HET, CHAM hoặc trống</summary>
        public string TinhTrang { get; set; } = string.Empty;
    }
}
