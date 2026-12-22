using MODELS.BASE;

namespace MODELS.HETHONG.HETHONGTHONGBAO.Dtos
{
    public class MODELThongBao : MODELBase
    {
        public Guid Id { get; set; }

        public string TieuDe { get; set; }

        public string? NoiDung { get; set; }

        public int? Type { get; set; }
        public List<string>? UserId { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    }

    /// <summary>Cảnh báo công việc của người đăng nhập và của nhân viên dưới quyền</summary>
    public class MODELCanhBaoViec
    {
        public int NguongNgay { get; set; }
        /// <summary>Có quyền xem chức năng công việc</summary>
        public bool CoQuyen { get; set; }
        public bool LaLanhDao { get; set; }
        public MODELCanhBaoNguoi? CaNhan { get; set; }
        public List<MODELCanhBaoNguoi> NhanVien { get; set; } = new();
    }

    public class MODELCanhBaoNguoi
    {
        public Guid Id { get; set; }
        public string UserName { get; set; } = "";
        public string Ten { get; set; } = "";
        public string? PhongBan { get; set; }
        /// <summary>Lần cuối phát sinh chi tiết công việc</summary>
        public DateTime? LanCuoi { get; set; }
        /// <summary>Số ngày làm việc chưa phát sinh chi tiết</summary>
        public int SoNgay { get; set; }
        public bool CoViec { get; set; }
        public bool CanhBaoNgay { get; set; }
        /// <summary>Việc đã đăng ký mà chưa có chi tiết nào</summary>
        public int ViecTrong { get; set; }
        public int ViecTrongDangMo { get; set; }
        public List<MODELViecTrong> Viec { get; set; } = new();
        public int NhacDangCho { get; set; }
        public DateTime? NhacGanNhat { get; set; }
        public string? NhacTrangThai { get; set; }
    }

    /// <summary>Ngày nghỉ công ty khai báo</summary>
    public class MODELNgayLe
    {
        public DateTime Ngay { get; set; }
        public string TenNgay { get; set; } = "";
    }

    /// <summary>Tổng kết công việc một kỳ: đầu kỳ cần làm gì, cuối kỳ làm được gì, kỳ sau có gì</summary>
    public class TongKetViecRequest
    {
        /// <summary>NGAY | TUAN | THANG</summary>
        public string? Ky { get; set; }
        public DateTime? Ngay { get; set; }
        /// <summary>Gồm cả nhân viên dưới quyền</summary>
        public bool Nhom { get; set; }
    }

    public class MODELTongKetViec
    {
        public string Ky { get; set; } = "NGAY";
        public DateTime Tu { get; set; }
        public DateTime Den { get; set; }
        public bool CoQuyen { get; set; }
        public bool LaLanhDao { get; set; }
        public int XongTruoc { get; set; }
        public double GioTruoc { get; set; }
        public int TreTruoc { get; set; }
        public int Xong { get; set; }
        public int XongTre { get; set; }
        public double Gio { get; set; }
        public int Moi { get; set; }
        /// <summary>Việc đang mở chưa xếp hạn</summary>
        public int ChuaCoHan { get; set; }
        public List<MODELTongKetViecMuc> Muc { get; set; } = new();
        public List<MODELTongKetNgay> TheoNgay { get; set; } = new();
        public List<MODELTongKetNguoi> Nguoi { get; set; } = new();
        /// <summary>Nhân viên dưới quyền vắng mặt hoặc làm nơi khác trong kỳ</summary>
        public List<MODELTongKetVang> Vang { get; set; } = new();
    }

    public class MODELTongKetVang
    {
        public string Ten { get; set; } = "";
        /// <summary>NGHIPHEP | TAINHA | CONGTAC</summary>
        public string Loai { get; set; } = "";
        public string? MoTa { get; set; }
        public DateTime Tu { get; set; }
        public DateTime Den { get; set; }
    }

    public class MODELTongKetViecMuc
    {
        public Guid Id { get; set; }
        public string Ten { get; set; } = "";
        public string? DuAn { get; set; }
        public Guid? NguoiId { get; set; }
        public string? Nguoi { get; set; }
        public DateTime? Han { get; set; }
        public DateTime? Xong { get; set; }
        public int TrangThaiId { get; set; }
        public double TienDo { get; set; }
        public double Gio { get; set; }
        /// <summary>QUAHAN | DENHAN | CHO | BATDAU | DANGLAM | KYSAU</summary>
        public string? Dau { get; set; }
        /// <summary>XONG | CHUYEN | CHO | CODONG | MOI | KYSAU</summary>
        public string? Cuoi { get; set; }
    }

    public class MODELTongKetNgay
    {
        public DateTime Ngay { get; set; }
        public double Gio { get; set; }
        public int Xong { get; set; }
        public int DenHan { get; set; }
    }

    public class MODELTongKetNguoi
    {
        public Guid Id { get; set; }
        public string UserName { get; set; } = "";
        public string Ten { get; set; } = "";
        public string? PhongBan { get; set; }
        public int QuaHan { get; set; }
        public int DenHan { get; set; }
        public int Xong { get; set; }
        public int Chuyen { get; set; }
        public int Cho { get; set; }
        public int KySau { get; set; }
        public double Gio { get; set; }
        public bool NghiPhep { get; set; }
        /// <summary>Có việc đang mở, kỳ có ngày làm việc đã qua mà chưa ghi giờ nào</summary>
        public bool ChuaGhi { get; set; }
    }

    public class MODELViecTrong
    {
        public Guid Id { get; set; }
        public string Ten { get; set; } = "";
        public string? DuAn { get; set; }
        public DateTime NgayTao { get; set; }
        public DateTime? Han { get; set; }
        public int TrangThaiId { get; set; }
    }

    public class MODELNhac
    {
        public Guid Id { get; set; }
        /// <summary>NHAC, TAICHINH, PHANHOI</summary>
        public string Loai { get; set; } = "";
        public string TieuDe { get; set; } = "";
        public string? NoiDung { get; set; }
        public string? Url { get; set; }
        public string MucDo { get; set; } = "warn";
        public string? NguoiGui { get; set; }
        public string? TenNguoiGui { get; set; }
        public string? TenNguoiNhan { get; set; }
        public DateTime NgayTao { get; set; }
        public DateTime NgayNhac { get; set; }
        public DateTime? NgayXuLy { get; set; }
        /// <summary>LAP: hiện lại đến khi xử lý; MOTLAN: hiện một lần</summary>
        public string Kieu { get; set; } = "LAP";
        public int Phut { get; set; }
        /// <summary>MOI, DAXEM, XONG, LYDO, DONG, HET</summary>
        public string TrangThai { get; set; } = "MOI";
        public string? LyDo { get; set; }
        public int Lan { get; set; }
        public bool DaXuLy { get; set; }
        public Guid? Goc { get; set; }
        public Guid? NguoiGuiId { get; set; }
        /// <summary>Tin nhắn: loại|id của đối tượng đang hỏi</summary>
        public string? DoiTuong { get; set; }
    }

    /// <summary>Bảng tin gộp: trả số lượng thông báo + danh sách nhắc việc/tin nhắn trong MỘT lời gọi,
    /// để client gọi một lần thay vì nhiều lần (nhanh hơn). Dữ liệu lấy lại từ các hàm sẵn có.</summary>
    public class MODELBangTin
    {
        public int SoLuong { get; set; }
        public List<MODELNhac> Nhac { get; set; } = new();
    }

    public class MODELDoiTuongNhan
    {
        public string Loai { get; set; } = "";
        public Guid Id { get; set; }
        public string TenLoai { get; set; } = "";
        public string TieuDe { get; set; } = "";
        public string? MoTa { get; set; }
        public List<MODELNguoiNhan> Nguoi { get; set; } = new();
        public List<string> CauHoi { get; set; } = new();
        public List<MODELNhac> TraoDoi { get; set; } = new();
    }

    public class MODELNguoiNhan
    {
        public Guid Id { get; set; }
        public string Ten { get; set; } = "";
        public string UserName { get; set; } = "";
        public List<string> VaiTro { get; set; } = new();
    }

    public class DoiTuongNhanRequest
    {
        public string? Loai { get; set; }
        public Guid Id { get; set; }
    }

    public class GuiTinNhanRequest : DoiTuongNhanRequest
    {
        public List<Guid>? UserIds { get; set; }
        public string? NoiDung { get; set; }
        public string? MucDo { get; set; }
    }

    public class MODELCanXem
    {
        public string Ma { get; set; } = "";
        public string Id { get; set; } = "";
        /// <summary>NGAY, HOMNAY, SAPTOI, THEODOI, BIET</summary>
        public string Nhom { get; set; } = "";
        public int Diem { get; set; }
        /// <summary>VIEC, KIEMTRA, NHAC, TAICHINH, PHANHOI, CHITIET, NHANVIEN, THONGBAO</summary>
        public string Loai { get; set; } = "";
        public string TieuDe { get; set; } = "";
        /// <summary>Vì sao cần xem</summary>
        public string LyDo { get; set; } = "";
        public string MucDo { get; set; } = "info";
        public string? NoiDung { get; set; }
        public string? DuAn { get; set; }
        public DateTime? Han { get; set; }
        public string? Url { get; set; }
        public string? ThaoTac { get; set; }
    }

    public class MODELTruyCap
    {
        public string Ky { get; set; } = "";
        public DateTime TuNgay { get; set; }
        public DateTime DenNgay { get; set; }
        public bool LaLanhDao { get; set; }
        public MODELTruyCapNguoi? CaNhan { get; set; }
        public List<MODELTruyCapNguoi> NhanVien { get; set; } = new();
    }

    public class MODELTruyCapNguoi
    {
        public Guid Id { get; set; }
        public string UserName { get; set; } = "";
        public string Ten { get; set; } = "";
        public string? PhongBan { get; set; }
        public int DangNhap { get; set; }
        public int ThaoTac { get; set; }
        public int SoNgay { get; set; }
        public DateTime? Dau { get; set; }
        public DateTime? Cuoi { get; set; }
        public List<MODELTruyCapNgay> Ngay { get; set; } = new();
    }

    public class MODELTruyCapNgay
    {
        public DateTime Ngay { get; set; }
        public int DangNhap { get; set; }
        public int ThaoTac { get; set; }
        public DateTime Dau { get; set; }
        public DateTime Cuoi { get; set; }
    }

    public class TruyCapRequest
    {
        public string? Ky { get; set; }
    }

    public class MODELNhacLichSu
    {
        public List<MODELNhac> Nhan { get; set; } = new();
        public List<MODELNhac> Gui { get; set; } = new();
    }

    public class GuiNhacRequest
    {
        public List<Guid> UserIds { get; set; } = new();
        public string TieuDe { get; set; } = "";
        public string? NoiDung { get; set; }
        public string Kieu { get; set; } = "LAP";
        public int Phut { get; set; } = 30;
        public string? MucDo { get; set; }
        public string? Url { get; set; }
        public Guid? CongViecId { get; set; }
    }

    /// <summary>Ghi chú cá nhân</summary>
    public class MODELGhiChu
    {
        public Guid Id { get; set; }
        public string TieuDe { get; set; } = "";
        public string Html { get; set; } = "";
        public bool Ghim { get; set; }
        public string? ThuMuc { get; set; }
        /// <summary>Ngày bỏ vào Đã xóa gần đây, sau 30 ngày thì xóa hẳn</summary>
        public DateTime? NgayXoa { get; set; }
        public DateTime NgayTao { get; set; }
        public DateTime NgaySua { get; set; }
        /// <summary>Lần sửa người dùng đang thấy; khác máy chủ thì không ghi đè</summary>
        public string? PhienBan { get; set; }
        public DateTime? Nhac { get; set; }
        /// <summary>Trống, NGAY, TUAN, THANG</summary>
        public string? Lap { get; set; }
        /// <summary>Đã đưa lịch nhắc sang Google Lịch qua Gmail</summary>
        public bool Gmail { get; set; }
        public string? ThongBaoThu { get; set; }
        public List<Guid> NguoiNhac { get; set; } = new();
    }

    /// <summary>Một mục trên lịch làm việc: GHICHU, VIEC, CONGTAC, NGHIPHEP, LE, GOOGLE</summary>
    public class MODELLich
    {
        public string Loai { get; set; } = "";
        public string Ten { get; set; } = "";
        public DateTime Tu { get; set; }
        public DateTime? Den { get; set; }
        public bool CaNgay { get; set; }
        public string? MoTa { get; set; }
        public string? DiaDiem { get; set; }
        public Guid? Id { get; set; }
        public string? Url { get; set; }
        public bool Tre { get; set; }
        /// <summary>Ghi chú lặp lại: NGAY, TUAN, THANG</summary>
        public string? Lap { get; set; }
        /// <summary>Đã gửi lịch sang Gmail hoặc nhắc người khác, dời giờ sẽ gửi lại</summary>
        public bool GuiThu { get; set; }
        /// <summary>Lịch người khác chia sẻ</summary>
        public string? Nguoi { get; set; }
        public Guid? NguoiId { get; set; }
        /// <summary>04/12/2026: tên dự án của mục Công việc — lịch gom nhóm / tô màu theo dự án</summary>
        public string? DuAn { get; set; }
    }

    public class MODELChiaSeLich
    {
        public List<MODELNguoiLich> ToiChiaSe { get; set; } = new();
        public List<MODELNguoiLich> ChiaSeToi { get; set; } = new();
    }

    public class MODELNguoiLich
    {
        public Guid Id { get; set; }
        public string Ten { get; set; } = "";
        /// <summary>BAN chỉ thấy giờ bận, CHITIET thấy tên và nơi</summary>
        public string MucDo { get; set; } = "BAN";
        public bool Google { get; set; }
    }

    public class ChiaSeLichRequest
    {
        public List<Guid> UserIds { get; set; } = new();
        public string? MucDo { get; set; }
        public bool Google { get; set; }
        public bool Bo { get; set; }
    }

    /// <summary>Thư mục, tệp Google Drive người dùng liên kết</summary>
    public class MODELDrive
    {
        public Guid Id { get; set; }
        public string Ten { get; set; } = "";
        /// <summary>Trống khi lưu là bỏ liên kết</summary>
        public string? Url { get; set; }
    }

    public class MODELLichLamViec
    {
        public List<MODELLich> Muc { get; set; } = new();
        public bool CoGoogle { get; set; }
        public string? LoiGoogle { get; set; }
    }

    public class LichLamViecRequest
    {
        public DateTime Tu { get; set; }
        public DateTime Den { get; set; }
        public string? Url { get; set; }
        /// <summary>Xem thêm lịch những người đã chia sẻ cho mình</summary>
        public List<Guid>? Nguoi { get; set; }
    }

    public class HenGhiChuRequest
    {
        public Guid Id { get; set; }
        /// <summary>Trống là bỏ nhắc</summary>
        public DateTime? Nhac { get; set; }
        public string? Lap { get; set; }
        public bool Gmail { get; set; }
        /// <summary>Nhắc cùng những người này</summary>
        public List<Guid>? NguoiKhac { get; set; }
    }

    /// <summary>Thư gửi cho chính người dùng, kèm lịch để Google Lịch tự thêm</summary>
    public class MODELThuGhiChu
    {
        public MODELGhiChu GhiChu { get; set; } = new();
        public string? Den { get; set; }
        public string TieuDe { get; set; } = "";
        public string Html { get; set; } = "";
        public string? Lich { get; set; }
        public string CachThuc { get; set; } = "REQUEST";
        public List<MODELThuGhiChu> Them { get; set; } = new();
    }

    /// <summary>Nhắn tin nội bộ</summary>
    public class MODELPhongChat
    {
        public Guid Id { get; set; }
        public string Ten { get; set; } = "";
        public bool Nhom { get; set; }
        public string? PhongBan { get; set; }
        public Guid? ChuId { get; set; }
        public bool LaChu { get; set; }
        public List<MODELNguoiLich> ThanhVien { get; set; } = new();
        public string? TinCuoi { get; set; }
        public DateTime? LucCuoi { get; set; }
        public int ChuaDoc { get; set; }
    }

    public class MODELTinChat
    {
        public Guid Id { get; set; }
        public Guid NguoiId { get; set; }
        public string Nguoi { get; set; } = "";
        public string Chu { get; set; } = "";
        public DateTime Luc { get; set; }
        public bool CuaToi { get; set; }
        public bool ThuHoi { get; set; }
        public bool HeThong { get; set; }
        public string? TraLoiNguoi { get; set; }
        public string? TraLoiChu { get; set; }
        public bool DaSua { get; set; }
        /// <summary>Tin của mình đã có người xem</summary>
        public bool DaXem { get; set; }
        public string? ChuyenTu { get; set; }
        /// <summary>Chỉ có khi báo tin mới: cuộc trò chuyện, tên nhóm</summary>
        public Guid? PhongId { get; set; }
        public string? Nhom { get; set; }
        public List<MODELCamXuc> CamXuc { get; set; } = new();
    }

    public class MODELCamXuc
    {
        public string Ky { get; set; } = "";
        public int So { get; set; }
        public bool CuaToi { get; set; }
    }

    public class MODELChat
    {
        public List<MODELPhongChat> Phong { get; set; } = new();
        public List<MODELTinChat> Tin { get; set; } = new();
        public MODELTinChat? Ghim { get; set; }
        public Guid? PhongId { get; set; }
        public int So { get; set; }
        /// <summary>Giờ máy chủ lúc đếm tin, gửi lại ở lần sau để lấy tin mới hơn</summary>
        public string? Luc { get; set; }
        /// <summary>Tên đăng nhập cần báo có tin mới</summary>
        public List<string> Bao { get; set; } = new();
    }

    public class ChatRequest
    {
        /// <summary>PHONG, TIN, GUI, TAO, SUA, THUHOI, SO, SUATIN, GHIM, CAMXUC, CHUYEN, TIM, LUU</summary>
        public string ThaoTac { get; set; } = "";
        public Guid? Id { get; set; }
        public Guid? PhongId { get; set; }
        public string? Chu { get; set; }
        public Guid? TraLoi { get; set; }
        public DateTime? Truoc { get; set; }
        public string? Ten { get; set; }
        public bool Nhom { get; set; }
        public List<Guid>? Them { get; set; }
        public List<Guid>? Bo { get; set; }
        public bool Roi { get; set; }
    }

    public class XuLyNhacRequest
    {
        public Guid Id { get; set; }
        public string ThaoTac { get; set; } = "";
        public string? LyDo { get; set; }
        public int? Phut { get; set; }
    }
}
