namespace MODELS.THONGKE.THONGKESOGIOCONG.Dtos
{
    public class MODELThongKeSoGioCong
    {
        public long? STT { get; set; }
        public Guid? Id { get; set; }
        public Guid? TaiKhoanId { get; set; }
        public string? UserName { get; set; }   // sp_ThongKe_SoGioCongNhanVien trả sẵn — dùng để lọc người có trả lương (30/11/2026)
        public string? HoTen { get; set; }
        public string? TenPhongBan { get; set; }
        public double? SoGioCong { get; set; }
        public double? SoGioOT { get; set; }
        public double? SoGioCongOTWeekend { get; set; }
        public int SoNgayChamCong { get; set; }
        public int TongCongViecChuaHoanThanh { get; set; }
        public int TongCongViecChoDuyet { get; set; }

        public double TongSoNgayLamViec { get; set; }
        public double? LechNgaySoVoiMayChamCong { get; set; }
        public double? TongGioHuongLuong { get; set; }
        public double? TongGioKhongHuongLuong { get; set; }
        public double? TongNgayHuongLuong { get; set; }
        public double? TongNgayKhongHuongLuong { get; set; }

        public double? TongSoGioCongTieuChuan { get; set; }

        public double? TongSoNgayCongTieuChuan { get; set; }
        // 11/12/2026 tối — giờ duyệt chia đều (đặc tả giờ công mục 4, sp_QCV_GioDuyetChia_TheoNguoi); sp_ThongKe_SoGioCongNhanVien KHÔNG trả cột này
        public double? GioDuyetChia { get; set; }
        // 11/12/2026 tối — giờ quy đổi KPI đã lưu (HR_DIEMTHANG GioQD: tự làm × hệ số độ khó + duyệt chia), cột riêng «Quy đổi KPI»
        public double? GioQuyDoiKPI { get; set; }
        // 11/12/2026 tối — tổng điểm tích luỹ đã lưu (HR_DIEMTHANG.DiemTichLuy) các tháng trong kỳ, chỉ đọc từ sp_QCV_GioDuyetChia_TheoNguoi bản 4
        public double? DiemTichLuy { get; set; }
        // 11/12/2026 tối — 1 = bỏ khỏi thống kê (nghỉ việc trong kỳ / không lương / Ban Giám Đốc), chỉ đọc từ sp_QCV_GioDuyetChia_TheoNguoi
        public bool? BoQua { get; set; }
        // 11/12/2026 tối — sp_QCV_GioDuyetChia_TheoNguoi bản 4 trả mọi tài khoản còn dùng với cờ này = 1 → người không có trong danh sách (không tài khoản) bị ẩn
        public bool? CoTaiKhoan { get; set; }
        // 11/12/2026 tối (chủ dự án «Lấy giờ từ công việc») — Σ giờ gốc đã ghi trong công việc cấp lá của tháng (HR_DIEMTHANG.ChiTietJson.GioGoc, gồm OT),
        // đọc từ sp_QCV_GioDuyetChia_TheoNguoi bản 6. BE dùng thay giờ làm việc ở tháng không có chấm công → cờ GioTuCongViec = true.
        public double? GioCongViec { get; set; }
        public bool? GioTuCongViec { get; set; }
    }
    public class GetThongKeGioCongPhongBanRequest
    {
        public int NamTu { get; set; }
        public int NamDen { get; set; }
    }
    public class ThongKeGioCongThang
    {
        public int Nam { get; set; }
        public int Thang { get; set; }
        public List<MODELThongKeSoGioCong> NhanVien { get; set; } = new();
    }
    public class MODELHeaderCaNhan
    {
        public int Nam { get; set; }
        public int Thang { get; set; }
        public double GioCongThang { get; set; }
        public int GioChuanThang { get; set; }
        public int TongCVThang { get; set; }
        public int CVChuaChiTietThang { get; set; }
        public int CVCoSoLieuThang { get; set; }
        public double GioCongNam { get; set; }
        public int GioChuanNam { get; set; }
        public int TongCVNam { get; set; }
        public int CVChuaChiTietNam { get; set; }
        public int CVCoSoLieuNam { get; set; }
        public int TongAssignTo { get; set; }
        public int SoNhanVienQuanLy { get; set; }
        public string NhanVienQuanLyJson { get; set; } = "[]";
        public double GioCongCaNhanThang { get; set; }
        public double GioCongBinhQuanThang { get; set; }
        public double GioCongCaNhanNam { get; set; }
        public double GioCongBinhQuanNam { get; set; }
        public string AssignToSendersJson { get; set; } = "[]";
        public int TongDuAnQuaHan { get; set; }
        public string DuAnQuaHanIds { get; set; } = string.Empty;
    }

    /// <summary>
    /// Tất cả việc đang chờ tài khoản đăng nhập duyệt / xác nhận (hiển thị ở header).
    /// </summary>
    public class MODELCanhBaoDuyet
    {
        public int Tong { get; set; }
        public List<MODELCanhBaoDuyetNhom> Nhom { get; set; } = new();
        /// <summary>Tên các chức năng không tải được, để không hiểu nhầm là đã duyệt hết.</summary>
        public List<string> KhongTaiDuoc { get; set; } = new();
        /// <summary>Chi tiết lỗi để BE ghi log, không trả về client.</summary>
        [System.Text.Json.Serialization.JsonIgnore]
        public List<string> LoiNoiBo { get; set; } = new();
    }

    public class MODELCanhBaoDuyetNhom
    {
        public string Ma { get; set; } = string.Empty;
        public string TenGoi { get; set; } = string.Empty;
        public int SoLuong { get; set; }
        /// <summary>Link đến chức năng, do FE gán theo Ma.</summary>
        public string? Url { get; set; }
        public List<MODELCanhBaoDuyetChiTiet> ChiTiet { get; set; } = new();
    }

    public class MODELCanhBaoDuyetChiTiet
    {
        public Guid Id { get; set; }
        public string TieuDe { get; set; } = string.Empty;
        public string? NguoiGui { get; set; }
        public DateTime? Ngay { get; set; }
    }
    // HR_TRALUONG_THANG (30/11/2026): người được trả lương theo tháng, đối chiếu từ chứng từ chi lương thật (sp_HR_TraLuong_DanhSach)
    public class MODELTraLuongThang { public Guid NhanSuId { get; set; } public int Nam { get; set; } public int Thang { get; set; } public string? Loai { get; set; } }
    // 11/12/2026 tối — danh sách loại trừ Kết quả tích luỹ (sp_QCV_ThongKe_LoaiTru, chỉ ceo). Nhom: DS đang áp dụng · CHON ứng viên · LS lịch sử
    public class MODELThongKeLoaiTru
    {
        public string? Nhom { get; set; }
        public string? Id { get; set; }
        public string? Loai { get; set; }
        public string? Theo { get; set; }
        public string? DoiTuongId { get; set; }
        public string? HoTen { get; set; }
        public string? UserName { get; set; }
        public string? MaNhanSu { get; set; }
        public string? PhongBan { get; set; }
        public string? GhiChu { get; set; }
        public string? NguoiTao { get; set; }
        public DateTime? NgayTao { get; set; }
        public string? NguoiXoa { get; set; }
        public DateTime? NgayXoa { get; set; }
    }
    public class ThongKeLoaiTruRequest
    {
        public string? Lenh { get; set; }
        public Guid? Id { get; set; }
        public Guid? TaiKhoanId { get; set; }
        public Guid? NhanSuId { get; set; }
        public string? Loai { get; set; }
        public string? LyDo { get; set; }
    }
}
