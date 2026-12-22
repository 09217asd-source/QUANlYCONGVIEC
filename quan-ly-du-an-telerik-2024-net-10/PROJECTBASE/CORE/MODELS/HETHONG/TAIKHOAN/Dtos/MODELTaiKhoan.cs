using System.Net;

namespace MODELS.HETHONG
{
    public class MODELTaiKhoan : MODELBase
    {
        public Guid Id { get; set; }
        public string? UserName { get; set; } = null!;
        public string VaiTro { get; set; }
        public Guid? VaiTroId { get; set; }
        public Guid? LoaiCongViecId { get; set; } = Guid.Empty;
        public string Tinh { get; set; }
        public Guid? TinhId { get; set; }
        public string Huyen { get; set; }
        public Guid? HuyenId { get; set; }
        public string Xa { get; set; }
        public Guid? XaId { get; set; }
        public Guid? DonViId { get; set; }
        public string? DonVi { get; set; }
        public Guid? PhongBanId { get; set; }
        public string? PhongBan { get; set; }
        public Guid? NguoiQuanLyId { get; set; }
        public string? NguoiQuanLy { get; set; }
        public Guid? ChucVuID { get; set; }
        public string? TenChucVu { get; set; }
        public Guid? LoaiTaiKhoanId { get; set; }
        public string? LoaiTaiKhoan { get; set; }
        public string? SoDienThoai { get; set; } = null!;
        public string? Email { get; set; } = null!;
        public string? HoLot { get; set; } = null!;
        public string? Ten { get; set; } = null!;
        public string? TenGoi { get; set; } = null!;
        public DateTime? NgaySinh { get; set; }
        public int? GioiTinh { get; set; }
        public string? AnhDaiDien { get; set; }
        public string? AnhChuKy { get; set; }
        public string? Token { get; set; }
        //public string? Guid { get; set; } = null!; //đây là password đã mã hóa
        public string HoVaTen => $"{HoLot} {Ten}";
        public bool IsChangePass { get; set; } = false;
        public bool IsActived { get; set; } = false;
        public string? SerialMayChamCong { get; set; }
        public int Level { get; set; } = 1;
        public string? MaNV { get; set; }
        public Guid? NhanSuId { get; set; }
        public string? LoaiCongViec { get; set; }
        public int? isUQ { get; set; } = 0;
        // 08/12/2026: hiển thị tài khoản bị khoá do đăng nhập sai (admin reset = mở khoá)
        public int CountLoginFail { get; set; } = 0;
        public bool KhoaDangNhapSai { get; set; } = false;
    }
    public class TreeDonViTaiKhoanModel
    {
        public Guid Id { get; set; }
        public Guid? ParentId { get; set; }
        public string TenGoi { get; set; }
        public bool IsDonVi { get; set; }
    }
    #region NGUOI DUNG ONLINE


    public class MODELThongKeOnline
    {
        /// <summary>Tổng số tài khoản đang được kích hoạt</summary>
        public int TongTaiKhoan { get; set; }
        public int SoOnline { get; set; }
        public int SoDangThaoTac { get; set; }
        public int SoKhongThaoTac { get; set; }
        public int SoNgoaiTuyen { get; set; }
        /// <summary>Số phút không thao tác thì chuyển sang trạng thái "không thao tác"</summary>
        public int SoPhutKhongThaoTac { get; set; }
        public DateTime ThoiDiem { get; set; }
        public List<MODELNguoiDungOnline> DanhSach { get; set; } = new List<MODELNguoiDungOnline>();
        public List<MODELOnlineTheoPhongBan> TheoPhongBan { get; set; } = new List<MODELOnlineTheoPhongBan>();
    }

    public class MODELNguoiDungOnline
    {
        public Guid Id { get; set; }
        public string UserName { get; set; } = "";
        public string HoTen { get; set; } = "";
        public string PhongBan { get; set; } = "";
        public string ChucVu { get; set; } = "";
        public string VaiTro { get; set; } = "";
        public DateTime DangNhapLuc { get; set; }
        public DateTime ThaoTacCuoi { get; set; }
        /// <summary>Số giây chưa thao tác, tính theo giờ máy chủ</summary>
        public int SoGiayKhongThaoTac { get; set; }
        public bool IsDangThaoTac { get; set; }
        public List<MODELThietBiOnline> ThietBi { get; set; } = new List<MODELThietBiOnline>();
    }

    public class MODELThietBiOnline
    {
        public string TenThietBi { get; set; } = "";
        public string IpAddress { get; set; } = "";
    }

    public class MODELOnlineTheoPhongBan
    {
        public string PhongBan { get; set; } = "";
        public int SoOnline { get; set; }
        public int TongTaiKhoan { get; set; }
    }
    /// <summary>
    /// Nhịp báo hiện diện do FE gửi lên thay cho trình duyệt của người dùng
    /// </summary>
    public class HeartbeatRequest
    {
        /// <summary>Mã trình duyệt (mỗi trình duyệt một mã, các tab dùng chung)</summary>
        public string? ClientId { get; set; }

        /// <summary>Số giây kể từ lần thao tác chuột/phím gần nhất</summary>
        public int IdleSeconds { get; set; }

        public string? IpAddress { get; set; }

        public string? UserAgent { get; set; }
    }
    /// <summary>
    /// Lưu các phiên đang online trong bộ nhớ của BE (không ghi DB).
    /// TAIKHOANService là Transient nên giữ đối tượng này ở biến static dùng chung. BE khởi động lại thì danh sách tự đầy lại sau một nhịp heartbeat.
    /// Nếu sau này chạy BE nhiều máy chủ (web farm) thì thay lớp này bằng kho dùng chung (Redis/SQL).
    /// </summary>
    public class NguoiDungOnlineStore
    {
        /// <summary>
        /// Quá thời gian này không có nhịp thì coi là đã rời đi. Trình duyệt gửi mỗi 45 giây,
        /// nhưng tab chạy nền có thể bị giãn tới 1 phút/lần nên phải chừa dư trên 2 nhịp.
        /// </summary>
        public static readonly TimeSpan HetHan = TimeSpan.FromSeconds(150);

        private const int SoPhienToiDaMoiNguoi = 10;
        private const int DoDaiClientId = 64;
        private const int IdleToiDa = 24 * 60 * 60;

        private readonly object _lock = new object();
        private readonly Dictionary<(Guid UserId, string ClientId), PhienOnline> _phien = new Dictionary<(Guid, string), PhienOnline>();
        private readonly TimeProvider _time;

        public NguoiDungOnlineStore(TimeProvider? time = null)
        {
            _time = time ?? TimeProvider.System;
        }

        private DateTime Now => _time.GetLocalNow().LocalDateTime;

        public void GhiNhan(Guid userId, string? clientId, int idleSeconds, DateTime? dangNhapLuc, string? ipAddress, string? userAgent)
        {
            var now = Now;
            var khoa = (userId, Cat(string.IsNullOrWhiteSpace(clientId) ? "default" : clientId.Trim(), DoDaiClientId));
            var thaoTac = now.AddSeconds(-Math.Clamp(idleSeconds, 0, IdleToiDa));
            var ip = IPAddress.TryParse(ipAddress, out var parsed)
                ? (parsed.IsIPv4MappedToIPv6 ? parsed.MapToIPv4() : parsed).ToString()
                : "";

            lock (_lock)
            {
                XoaHetHan(now);

                _phien.TryGetValue(khoa, out var cu);
                // Nhiều tab cùng trình duyệt: tab nào vừa thao tác thì lấy theo tab đó
                if (cu != null && cu.ThaoTacCuoi > thaoTac) thaoTac = cu.ThaoTacCuoi;

                _phien[khoa] = new PhienOnline
                {
                    UserId = userId,
                    IpAddress = ip,
                    ThietBi = MoTaThietBi(userAgent),
                    DangNhapLuc = dangNhapLuc ?? cu?.DangNhapLuc ?? now,
                    ThaoTacCuoi = thaoTac,
                    NhipCuoi = now
                };

                // ClientId do trình duyệt tự khai nên phải chặn trên, tránh phình bộ nhớ
                var thua = _phien.Where(x => x.Key.UserId == userId)
                    .OrderByDescending(x => x.Value.NhipCuoi)
                    .Skip(SoPhienToiDaMoiNguoi)
                    .Select(x => x.Key)
                    .ToList();
                foreach (var key in thua) _phien.Remove(key);
            }
        }

        public void Xoa(Guid userId)
        {
            lock (_lock)
            {
                foreach (var key in _phien.Keys.Where(x => x.UserId == userId).ToList()) _phien.Remove(key);
            }
        }

        public List<PhienOnline> LayDanhSach()
        {
            lock (_lock)
            {
                XoaHetHan(Now);
                return _phien.Values.ToList();
            }
        }

        public int DemNguoiOnline()
        {
            lock (_lock)
            {
                XoaHetHan(Now);
                return _phien.Keys.Select(x => x.UserId).Distinct().Count();
            }
        }

        private void XoaHetHan(DateTime now)
        {
            foreach (var key in _phien.Where(x => now - x.Value.NhipCuoi > HetHan).Select(x => x.Key).ToList()) _phien.Remove(key);
        }

        private static string Cat(string value, int max) => value.Length <= max ? value : value.Substring(0, max);

        /// <summary>
        /// Rút gọn User-Agent thành dạng "Chrome · Windows". Thứ tự kiểm tra quan trọng:
        /// Edge/Opera/Cốc Cốc đều chứa chuỗi "Chrome", và Chrome chứa chuỗi "Safari".
        /// </summary>
        public static string MoTaThietBi(string? userAgent)
        {
            if (string.IsNullOrWhiteSpace(userAgent)) return "Không xác định";
            bool Co(string s) => userAgent.Contains(s, StringComparison.OrdinalIgnoreCase);

            var trinhDuyet = Co("Edg/") || Co("EdgA/") || Co("EdgiOS/") ? "Edge"
                : Co("OPR/") ? "Opera"
                : Co("coc_coc_browser") ? "Cốc Cốc"
                : Co("Firefox/") || Co("FxiOS/") ? "Firefox"
                : Co("Chrome/") || Co("CriOS/") ? "Chrome"
                : Co("Safari/") ? "Safari"
                : "Trình duyệt khác";

            var heDieuHanh = Co("Windows") ? "Windows"
                : Co("Android") ? "Android"
                : Co("iPhone") ? "iPhone"
                : Co("iPad") ? "iPad"
                : Co("Mac OS X") ? "macOS"
                : Co("Linux") ? "Linux"
                : "";

            return heDieuHanh == "" ? trinhDuyet : trinhDuyet + " · " + heDieuHanh;
        }
    }

    public class PhienOnline
    {
        public Guid UserId { get; set; }
        public string IpAddress { get; set; } = "";
        public string ThietBi { get; set; } = "";
        public DateTime DangNhapLuc { get; set; }
        public DateTime ThaoTacCuoi { get; set; }
        public DateTime NhipCuoi { get; set; }
    }
    #endregion

    /// <summary>Đa đơn vị: một dòng tài khoản ↔ đơn vị khai thác (bảng TAIKHOAN_DONVI)</summary>
    public class MODELTaiKhoanDonVi
    {
        public Guid Id { get; set; }
        public Guid TaiKhoanId { get; set; }
        public Guid DonViId { get; set; }
        public string? TenDonVi { get; set; }
        public Guid? VaiTroId { get; set; }
        public string? TenVaiTro { get; set; }
        public bool IsMacDinh { get; set; }
        public bool IsDangChon { get; set; }
        public bool IsXemTatCa { get; set; }
        public bool IsActived { get; set; }
    }
}
