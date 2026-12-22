using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using TL;

namespace BE.Helper
{
    /* ===== ĐỒNG BỘ THÔNG BÁO CÁ NHÂN SANG TELEGRAM 1-1 (13/12/2026) =====
       Ghi chú: DOCUMENTS/ClaudeMemory/telegram-thongbao-1312.md · SQL: DOCUMENTS/HeThong/Telegram/telegram_thongbao_13-12.sql
       - Hook DUY NHẤT: TelegramMessageQueueService gọi sp_HT_Telegram_LayViec (chép thông báo cá nhân mới từ DUAN_THONGBAO_NHACVIEC
         + THONGBAO_NGUOIDUNG vào HT_TELEGRAM_HANGDOI) → nhận lô (sp_HT_Telegram_NhanViec) → nhắn 1-1 bằng WTelegramClient.
       - Bí mật: ApiHash lưu «tg1:» (AES-256-GCM), SessionData lưu bản mã AES-256-GCM. Khoá = SHA-256 của biến môi trường SB_TELEGRAM_KEY
         → SB_DB_KEY → khoá nhúng (khuyên đặt SB_TELEGRAM_KEY trên máy chủ). Mã OTP / mật khẩu 2 lớp chỉ đi qua bộ nhớ, không ghi đâu cả.
       - Nhiều máy chủ / hai bản BE lúc cập nhật không gián đoạn: chỉ máy giữ khoá sp_getapplock 'SB_TELEGRAM' mới chạy phiên Telegram
         (một phiên chạy hai nơi sẽ bị Telegram huỷ).
       - Chống flood: giới hạn SoTinPhut tin/phút, FLOOD_WAIT_X → hoãn việc X giây (X > 60: tạm dừng cả hàng đợi), PEER_FLOOD → dừng 1 giờ;
         lỗi khác thử lại tối đa 5 lần (2, 4, 8, 16 phút); nhật ký = chính bảng hàng đợi (trạng thái, lỗi, giờ gửi).
       - Tắt hẳn dịch vụ trên một máy chủ: appsettings "Telegram:Bat": false. */
    public sealed class TelegramKetNoi : IDisposable
    {
        public const string MA_QUYEN = "cauhinhhethong_telegramcontroller";
        private const string KHOA_NHUNG = "SmartBee|HiNova|Telegram|2026-12-13|k3Vn8Qp2Lr6Tx9Wd";
        private readonly IConfiguration _config; private readonly IEncryptDecrypt _enc;
        private readonly SemaphoreSlim _khoa = new(1, 1);
        private WTelegram.Client? _client;          // phiên đang dùng để gửi
        private WTelegram.Client? _dangNhap;        // phiên đang đăng nhập dở (chờ mã / mật khẩu)
        private string? _canNhap;
        private byte[]? _phienTam;                 // phiên của client đang đăng nhập dở — chỉ ghi DB khi đăng nhập xong
        private DateTime? _phienLuc;                // LastConnectedAt của phiên _client đã nạp — đổi thì nạp lại
        public bool GiuKhoa { get; set; }           // máy này đang giữ khoá chạy hàng đợi

        public TelegramKetNoi(IConfiguration config, IEncryptDecrypt enc)
        {
            _config = config; _enc = enc;
            WTelegram.Helpers.Log = (lv, s) => { };   // thư viện mặc định ghi Console — tắt (có thể chứa số điện thoại)
        }

        // ---------- DB ----------
        public SqlConnection Mo()
        {
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext")!));
            cn.Open(); return cn;
        }
        public string ChuoiKetNoi() => _enc.DecryptText(_config.GetConnectionString("DatabaseContext")!);
        public static object Db(object? v) => v ?? DBNull.Value;
        public static List<Dictionary<string, object?>> Ds(SqlConnection cn, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        public static int Chay(SqlConnection cn, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            return cmd.ExecuteNonQuery();
        }
        public static string Cat(string? s, int n) => string.IsNullOrEmpty(s) ? "" : (s.Length > n ? s[..n] : s);

        // ---------- mã hoá bí mật ----------
        private static byte[] Khoa()
        {
            var k = Environment.GetEnvironmentVariable("SB_TELEGRAM_KEY");
            if (string.IsNullOrWhiteSpace(k)) k = Environment.GetEnvironmentVariable("SB_DB_KEY");
            if (string.IsNullOrWhiteSpace(k)) k = KHOA_NHUNG;
            return SHA256.HashData(Encoding.UTF8.GetBytes("telegram|" + k));
        }
        public static byte[] MaHoa(byte[] ban)
        {
            var nonce = RandomNumberGenerator.GetBytes(12); var ma = new byte[ban.Length]; var the = new byte[16];
            using (var aes = new AesGcm(Khoa(), 16)) aes.Encrypt(nonce, ban, ma, the);
            var goi = new byte[28 + ma.Length];
            Buffer.BlockCopy(nonce, 0, goi, 0, 12); Buffer.BlockCopy(the, 0, goi, 12, 16); Buffer.BlockCopy(ma, 0, goi, 28, ma.Length);
            return goi;
        }
        public static byte[] GiaiMa(byte[] goi)
        {
            if (goi == null || goi.Length < 29) throw new InvalidOperationException("Dữ liệu Telegram đã mã hoá bị hỏng.");
            var ban = new byte[goi.Length - 28];
            try { using var aes = new AesGcm(Khoa(), 16); aes.Decrypt(goi.AsSpan(0, 12), goi.AsSpan(28), goi.AsSpan(12, 16), ban); }
            catch (CryptographicException) { throw new InvalidOperationException("Không giải mã được dữ liệu Telegram — khoá SB_TELEGRAM_KEY / SB_DB_KEY khác lúc lưu. Nhập lại API Hash và đăng nhập lại."); }
            return ban;
        }
        public static string MaHoaChuoi(string s) => "tg1:" + Convert.ToBase64String(MaHoa(Encoding.UTF8.GetBytes(s)));
        public static string GiaiMaChuoi(string? s)
        {
            if (string.IsNullOrWhiteSpace(s)) return "";
            if (!s.StartsWith("tg1:", StringComparison.Ordinal)) throw new InvalidOperationException("API Hash chưa được mã hoá đúng dạng — nhập lại.");
            return Encoding.UTF8.GetString(GiaiMa(Convert.FromBase64String(s[4..])));
        }

        // ---------- cấu hình ----------
        public sealed class CauHinh
        {
            public bool IsEnabled; public int ApiId; public string ApiHash = ""; public string AppTitle = ""; public string ShortName = "";
            public string AppUrl = ""; public string PhoneNumber = ""; public long? DefaultGroupId; public byte[]? Session;
            public string ConnectionStatus = ""; public DateTime? LastConnectedAt; public int SoTinPhut = 20; public DateTime? TamDungDen; public bool TuDongBo = true; public int TuXoaSauNgay = 5; public DateTime? GuiBuYeuCau; public DateTime? DanhBaYeuCau; public DateTime? DanhBaLuc;
            public int SoMucMoiTin = 5; public int ChoDocPhut = 5;   // bản 10: mỗi tin tối đa N mục; chưa đọc thì chờ N phút
        }
        public CauHinh DocCauHinh(SqlConnection cn)
        {
            var d = Ds(cn, "SELECT IsEnabled, ApiId, ApiHash, AppTitle, ShortName, AppUrl, PhoneNumber, DefaultGroupId, SessionData, ConnectionStatus, LastConnectedAt, SoTinPhut, TamDungDen, TuDongBo, TuXoaSauNgay, GuiBuYeuCau, DanhBaYeuCau, DanhBaLuc, SoMucMoiTin, ChoDocPhut FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1").FirstOrDefault()
                    ?? throw new InvalidOperationException("Chưa có bảng cấu hình Telegram (chạy telegram_thongbao_13-12.sql).");
            var c = new CauHinh
            {
                IsEnabled = Convert.ToBoolean(d["IsEnabled"]), ApiId = Convert.ToInt32(d["ApiId"]), AppTitle = Convert.ToString(d["AppTitle"]) ?? "",
                ShortName = Convert.ToString(d["ShortName"]) ?? "", AppUrl = Convert.ToString(d["AppUrl"]) ?? "", PhoneNumber = Convert.ToString(d["PhoneNumber"]) ?? "",
                DefaultGroupId = d["DefaultGroupId"] as long?, ConnectionStatus = Convert.ToString(d["ConnectionStatus"]) ?? "",
                LastConnectedAt = d["LastConnectedAt"] as DateTime?, SoTinPhut = Math.Clamp(Convert.ToInt32(d["SoTinPhut"]), 1, 60), TamDungDen = d["TamDungDen"] as DateTime?, TuDongBo = d["TuDongBo"] is bool tb ? tb : true, TuXoaSauNgay = d["TuXoaSauNgay"] is int xn ? Math.Clamp(xn, 0, 365) : 5, GuiBuYeuCau = d["GuiBuYeuCau"] as DateTime?, DanhBaYeuCau = d["DanhBaYeuCau"] as DateTime?, DanhBaLuc = d["DanhBaLuc"] as DateTime?,
                SoMucMoiTin = d["SoMucMoiTin"] is int sm ? Math.Clamp(sm, 1, 20) : 5, ChoDocPhut = d["ChoDocPhut"] is int cp ? Math.Clamp(cp, 0, 120) : 5
            };
            try { c.ApiHash = GiaiMaChuoi(Convert.ToString(d["ApiHash"])); } catch { c.ApiHash = ""; }
            if (d["SessionData"] is byte[] b && b.Length > 0) { try { c.Session = GiaiMa(b); } catch { c.Session = null; } }
            return c;
        }
        public void DatTrangThai(string trangThai, string? loi = null, bool ketNoi = false)
        {
            try
            {
                using var cn = Mo();
                Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET ConnectionStatus = @t, LoiCuoi = CASE WHEN @l IS NULL THEN LoiCuoi ELSE @l END" + (ketNoi ? ", LastConnectedAt = GETDATE()" : "") + " WHERE Id = 1",
                    ("@t", trangThai), ("@l", loi == null ? null : Cat(loi, 1000)));
            }
            catch { }
        }

        private WTelegram.Client TaoClient(CauHinh c, byte[]? phien, Action<byte[]> luu, bool tungBuoc = false)
        {
            if (c.ApiId <= 0 || c.ApiHash == "") throw new InvalidOperationException("Chưa nhập API ID / API Hash Telegram.");
            string? cfg(string k) => k switch
            {
                "api_id" => c.ApiId.ToString(),
                "api_hash" => c.ApiHash,
                "phone_number" => c.PhoneNumber,
                "device_model" => string.IsNullOrWhiteSpace(c.ShortName) ? "SmartBee" : c.ShortName,
                "app_version" => string.IsNullOrWhiteSpace(c.AppTitle) ? "SmartBee" : c.AppTitle,
                "system_lang_code" or "lang_code" => "vi",
                // đăng nhập từng bước: thư viện hỏi config trước — trả null để Login() trả về «verification_code» / «password» cho màn nhập (sửa lỗi 13/12)
                "verification_code" or "password" or "first_name" or "last_name" or "email" or "email_verification_code" or "bot_token" when tungBuoc => null,
                // phiên chạy nền: không bao giờ hỏi bàn phím trên máy chủ — báo lỗi để admin đăng nhập lại trên màn cấu hình
                "verification_code" or "password" or "first_name" or "last_name" or "email" or "email_verification_code" or "bot_token"
                    => throw new InvalidOperationException("Cần nhập «" + k + "» trên màn Cấu hình › Telegram."),
                _ => null
            };
            return new WTelegram.Client(cfg, phien, luu) { FloodRetryThreshold = 0 };
        }
        private void LuuPhien(byte[] phien)
        {
            // chỉ ghi khi DB vẫn là phiên này (đăng nhập lại ở nơi khác → LastConnectedAt đổi → không ghi đè phiên mới bằng phiên cũ)
            try { using var cn = Mo(); Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET SessionData = @b WHERE Id = 1 AND SessionData IS NOT NULL AND (ABS(DATEDIFF(MILLISECOND, LastConnectedAt, @p)) < 5 OR (@p IS NULL AND LastConnectedAt IS NULL))", ("@b", MaHoa(phien)), ("@p", _phienLuc)); }
            catch { }
        }

        // ---------- đăng nhập từng bước (admin nhập mã OTP / mật khẩu 2 lớp trên màn) ----------
        /// <param name="buoc">BATDAU (gửi mã về Telegram của số điện thoại cấu hình) · MA · MATKHAU · HUY</param>
        public async Task<object> DangNhap(string buoc, string? giaTri)
        {
            await _khoa.WaitAsync();
            try
            {
                using var cn = Mo(); var c = DocCauHinh(cn);
                buoc = (buoc ?? "").Trim().ToUpperInvariant();
                if (buoc == "HUY") { _dangNhap?.Dispose(); _dangNhap = null; _canNhap = null; DatTrangThai(c.Session != null ? "Connected" : "Disconnected"); return new { CanNhap = (string?)null, Huy = true }; }
                string? can;
                if (buoc == "BATDAU")
                {
                    if (string.IsNullOrWhiteSpace(c.PhoneNumber)) throw new InvalidOperationException("Chưa nhập số điện thoại tài khoản Telegram gửi tin.");
                    _dangNhap?.Dispose();
                    _phienTam = null;
                    _dangNhap = TaoClient(c, null, b => _phienTam = b, tungBuoc: true);   // phiên mới chỉ ghi DB khi đăng nhập xong
                    can = await _dangNhap.Login(c.PhoneNumber);
                }
                else
                {
                    if (_dangNhap == null || _canNhap == null) throw new InvalidOperationException("Phiên đăng nhập đã hết — bấm «Gửi mã đăng nhập» lại.");
                    if (string.IsNullOrWhiteSpace(giaTri)) throw new InvalidOperationException(buoc == "MA" ? "Nhập mã Telegram vừa gửi." : "Nhập mật khẩu xác minh 2 bước.");
                    if (buoc == "MA" && _canNhap != "verification_code") throw new InvalidOperationException("Đang chờ: " + MoTaCan(_canNhap));
                    if (buoc == "MATKHAU" && _canNhap != "password") throw new InvalidOperationException("Đang chờ: " + MoTaCan(_canNhap));
                    can = await _dangNhap.Login(giaTri.Trim());
                }
                if (can == null)
                {
                    // xong: lưu phiên (mã hoá) + bắt đầu gửi từ lúc này (không gửi dồn)
                    var ten = _dangNhap.User?.MainUsername ?? _dangNhap.User?.first_name ?? "";
                    _client?.Dispose(); _client = null;
                    var tam = _dangNhap; _dangNhap = null; _canNhap = null;
                    tam.Dispose();   // phiên chạy thật do máy giữ khoá nạp lại từ DB (tránh một phiên chạy hai nơi)
                    if (_phienTam == null || _phienTam.Length == 0) throw new InvalidOperationException("Đăng nhập xong nhưng không lấy được phiên — thử lại.");
                    Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET SessionData = @b WHERE Id = 1", ("@b", MaHoa(_phienTam))); _phienTam = null;
                    Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET ConnectionStatus = N'Connected', LastConnectedAt = GETDATE(), GuiTu = GETDATE(), LoiCuoi = NULL, TamDungDen = NULL WHERE Id = 1");
                    return new { CanNhap = (string?)null, DaKetNoi = true, TaiKhoan = ten };
                }
                if (can is not ("verification_code" or "password"))
                {
                    _dangNhap?.Dispose(); _dangNhap = null; _canNhap = null;
                    throw new InvalidOperationException(can == "name" ? "Số điện thoại chưa có tài khoản Telegram — tạo tài khoản bằng ứng dụng Telegram trước." : "Telegram yêu cầu thêm «" + can + "» — chưa hỗ trợ.");
                }
                _canNhap = can;
                DatTrangThai(can == "password" ? "WaitingPassword" : "WaitingCode");
                return new { CanNhap = can, MoTa = MoTaCan(can) };
            }
            catch (RpcException ex)
            {
                if (ex.Message is "PHONE_CODE_INVALID" or "PASSWORD_HASH_INVALID") throw new InvalidOperationException(ex.Message == "PHONE_CODE_INVALID" ? "Mã không đúng — nhập lại." : "Mật khẩu xác minh 2 bước không đúng — nhập lại.");
                _dangNhap?.Dispose(); _dangNhap = null; _canNhap = null;
                DatTrangThai("Error", "Đăng nhập: " + MoTaLoi(ex));
                throw new InvalidOperationException("Telegram từ chối: " + MoTaLoi(ex));
            }
            finally { _khoa.Release(); }
        }
        private static string MoTaCan(string? can) => can switch { "verification_code" => "mã đăng nhập Telegram vừa gửi về ứng dụng Telegram của số điện thoại cấu hình", "password" => "mật khẩu xác minh 2 bước (2FA)", _ => can ?? "" };
        public static string MoTaLoi(RpcException ex) => ex.Code == 420 ? $"FLOOD_WAIT — phải chờ {ex.X} giây" : ex.Message + (ex.X > 0 ? " (" + ex.X + ")" : "");
        public string? DangCho => _canNhap;

        public async Task DangXuat()
        {
            await _khoa.WaitAsync();
            try
            {
                using var cn = Mo(); var c = DocCauHinh(cn);
                try { if (_client == null && c.Session != null && c.ApiHash != "") { _client = TaoClient(c, c.Session, _ => { }); await _client.ConnectAsync(); } if (_client != null) await _client.Auth_LogOut(); } catch { }
                _client?.Dispose(); _client = null; _dangNhap?.Dispose(); _dangNhap = null; _canNhap = null;
                Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET SessionData = NULL, ConnectionStatus = N'Disconnected', LoiCuoi = NULL WHERE Id = 1");
            }
            finally { _khoa.Release(); }
        }

        /// <summary>Client đã đăng nhập để gửi (nạp phiên từ DB; phiên đổi — đăng nhập lại ở máy khác — thì nạp lại). null = chưa sẵn sàng.</summary>
        public async Task<WTelegram.Client?> LayClient(CauHinh c)
        {
            await _khoa.WaitAsync();
            try
            {
                if (c.Session == null || c.ApiHash == "" || !c.IsEnabled) { _client?.Dispose(); _client = null; return null; }
                if (_client != null && !_client.Disconnected && _phienLuc == c.LastConnectedAt) return _client;
                _client?.Dispose();
                _client = TaoClient(c, c.Session, LuuPhien); _phienLuc = c.LastConnectedAt;
                await _client.ConnectAsync();
                if (_client.UserId == 0) { _client.Dispose(); _client = null; DatTrangThai("Disconnected", "Phiên Telegram không còn hiệu lực — đăng nhập lại."); return null; }
                return _client;
            }
            catch (RpcException ex) when (ex.Code == 401)
            {
                _client?.Dispose(); _client = null;
                DatTrangThai("Disconnected", "Phiên Telegram bị huỷ (" + ex.Message + ") — đăng nhập lại.");
                return null;
            }
            finally { _khoa.Release(); }
        }
        public void BoClient() { try { _client?.Dispose(); } catch { } _client = null; }

        public static string ChuanSdt(string? s)
        {
            var d = Regex.Replace(s ?? "", @"[^\d+]", "");
            if (d.StartsWith("+")) d = "+" + d[1..].Replace("+", "");
            else if (d.StartsWith("00")) d = "+" + d[2..];
            else if (d.StartsWith("0")) d = "+84" + d[1..];
            else if (d.StartsWith("84") && d.Length >= 11) d = "+" + d;
            return Regex.IsMatch(d, @"^\+\d{8,15}$") ? d : "";
        }
        public static string ChuanTen(string? s)
        {
            var t = (s ?? "").Trim();
            t = Regex.Replace(t, @"^(https?://)?(www\.)?(t\.me|telegram\.me)/", "", RegexOptions.IgnoreCase).TrimStart('@').Trim().Trim('/');
            return Regex.IsMatch(t, @"^[A-Za-z][A-Za-z0-9_]{4,31}$") ? t : "";
        }

        public void Dispose() { try { _client?.Dispose(); _dangNhap?.Dispose(); } catch { } }
    }

    /// <summary>Hàng đợi gửi thông báo cá nhân qua Telegram 1-1 (BackgroundService).</summary>
    public sealed class TelegramMessageQueueService : BackgroundService
    {
        private readonly TelegramKetNoi _tg; private readonly IConfiguration _config;
        private SqlConnection? _cnKhoa;
        // bản 12 (14/12, chủ dự án «khi gửi thông tin: ghi tóm tắt, không ghi tên dự án»): tên / mã dự án trong tiêu đề, nội dung thay bằng «dự án»
        private System.Text.RegularExpressions.Regex? _reDuAn; private DateTime _reDuAnLuc = DateTime.MinValue;
        private void NapDuAn(SqlConnection cn)
        {
            if (_reDuAn != null && (DateTime.Now - _reDuAnLuc).TotalMinutes < 10) return;
            _reDuAnLuc = DateTime.Now;
            var ds = TelegramKetNoi.Ds(cn, @"SELECT v FROM (SELECT LTRIM(RTRIM(TenDuAn)) v FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted, 0) = 0
                    UNION SELECT LTRIM(RTRIM(MaDuAn)) FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted, 0) = 0) x
                WHERE LEN(v) >= 4").Select(x => Convert.ToString(x["v"]) ?? "").Where(x => x.Length >= 4)
                // tên chung chung (ngắn, chỉ chữ — «Việc công ty», «Bán hàng») dễ trùng câu thường → không thay
                .Where(x => x.Length > 15 || System.Text.RegularExpressions.Regex.IsMatch(x, @"[\d_.\-/]"))
                .Distinct(StringComparer.OrdinalIgnoreCase)
                .OrderByDescending(x => x.Length).Select(System.Text.RegularExpressions.Regex.Escape).ToList();
            _reDuAn = ds.Count == 0 ? null : new System.Text.RegularExpressions.Regex("(?<![\\p{L}\\p{N}_.])(?:" + string.Join("|", ds) + ")(?![\\p{L}\\p{N}_])",
                System.Text.RegularExpressions.RegexOptions.IgnoreCase | System.Text.RegularExpressions.RegexOptions.CultureInvariant, TimeSpan.FromSeconds(2));
        }
        /// <summary>Bỏ tên / mã dự án khỏi chữ gửi Telegram (thay «dự án», gộp «dự án dự án»).</summary>
        private string? AnDuAn(string? t)
        {
            if (string.IsNullOrEmpty(t) || _reDuAn == null) return t;
            try
            {
                var r = _reDuAn.Replace(t, "dự án");
                r = System.Text.RegularExpressions.Regex.Replace(r, @"(?i)(dự án)(\s*[«""'(\[]?\s*dự án\s*[»""')\]]?)+", "$1");
                r = System.Text.RegularExpressions.Regex.Replace(r, @"(?i)dự án\s*[:\-–]\s*dự án", "dự án");
                r = System.Text.RegularExpressions.Regex.Replace(r, @"dự án\s+([,.;:])", "dự án$1");
                return r.StartsWith("dự án") ? "D" + r[1..] : r;
            }
            catch (System.Text.RegularExpressions.RegexMatchTimeoutException) { return t; }
        }
        private DateTime _docLuc = DateTime.MinValue, _layLuc = DateTime.MinValue, _donLuc = DateTime.MinValue, _dongBoLuc = DateTime.MinValue, _khoaLuc = DateTime.MinValue, _xoaLuc = DateTime.MinValue, _xoaHoanDen = DateTime.MinValue;
        private readonly string _may = Cat(Environment.MachineName + ":" + Environment.ProcessId, 100);
        public TelegramMessageQueueService(TelegramKetNoi tg, IConfiguration config) { _tg = tg; _config = config; }
        private static string Cat(string? s, int n) => TelegramKetNoi.Cat(s, n);

        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            if (string.Equals(_config["Telegram:Bat"], "false", StringComparison.OrdinalIgnoreCase)) return;
            try { await Task.Delay(TimeSpan.FromSeconds(45), stop); } catch { return; }
            while (!stop.IsCancellationRequested)
            {
                int cho = 20;
                try { cho = await MotVong(stop); }
                catch (OperationCanceledException) { break; }
                catch (Exception ex) { _tg.DatTrangThai("Error", "Hàng đợi: " + ex.Message); cho = 60; }
                try { await Task.Delay(TimeSpan.FromSeconds(cho), stop); } catch { break; }
            }
            _tg.BoClient(); try { _cnKhoa?.Dispose(); } catch { }
        }

        /// <summary>Giữ khoá chạy (một máy) bằng sp_getapplock mức phiên trên một kết nối riêng mở lâu.</summary>
        private bool GiuKhoa()
        {
            try
            {
                if (_cnKhoa != null && _cnKhoa.State == ConnectionState.Open)
                {
                    using var k = new SqlCommand("SELECT APPLOCK_MODE('public', 'SB_TELEGRAM', 'Session')", _cnKhoa);
                    if (Convert.ToString(k.ExecuteScalar()) == "Exclusive") return _tg.GiuKhoa = true;
                }
                _cnKhoa?.Dispose();
                _cnKhoa = new SqlConnection(_tg.ChuoiKetNoi().TrimEnd(';') + ";Pooling=false");   // kết nối riêng giữ khoá, không trả về pool
                _cnKhoa.Open();
                using var cmd = new SqlCommand("DECLARE @r int; EXEC @r = sp_getapplock @Resource = 'SB_TELEGRAM', @LockMode = 'Exclusive', @LockOwner = 'Session', @LockTimeout = 0; SELECT @r", _cnKhoa);
                var ok = Convert.ToInt32(cmd.ExecuteScalar()) >= 0;
                if (!ok) { _cnKhoa.Dispose(); _cnKhoa = null; }
                return _tg.GiuKhoa = ok;
            }
            catch { try { _cnKhoa?.Dispose(); } catch { } _cnKhoa = null; return _tg.GiuKhoa = false; }
        }

        private async Task<int> MotVong(CancellationToken stop)
        {
            if (!GiuKhoa()) { _tg.BoClient(); return 60; }
            using var cn = _tg.Mo();
            var c = _tg.DocCauHinh(cn);
            if (!c.IsEnabled || c.ApiHash == "" || c.Session == null) { _tg.BoClient(); return 30; }
            if (c.TamDungDen is DateTime td && td > DateTime.Now) return Math.Clamp((int)(td - DateTime.Now).TotalSeconds + 1, 5, 300);

            // khoá người nghỉ (15 phút) + xoá tin theo yêu cầu / tự xoá (30 giây); Telegram báo giới hạn tốc độ thì chỉ hoãn phần xoá, không dừng gửi
            if (DateTime.Now >= _xoaHoanDen)
            {
                try
                {
                    if ((DateTime.Now - _khoaLuc).TotalMinutes >= 15) { _khoaLuc = DateTime.Now; await KhoaNghiViec(cn, c); }
                    if ((DateTime.Now - _xoaLuc).TotalSeconds >= 30) { _xoaLuc = DateTime.Now; await XoaTheoYeuCau(cn, c); }
                    // bản 9: đọc danh bạ tài khoản công ty (30 phút / khi quản trị bấm)
                    if (c.DanhBaYeuCau != null || c.DanhBaLuc == null || (DateTime.Now - c.DanhBaLuc.Value).TotalMinutes >= 30) await DongBoDanhBa(cn, c);
                }
                catch (RpcException ex) when (ex.Code == 420 || ex.Message is "PEER_FLOOD" or "FLOOD_PREMIUM_WAIT")
                {
                    _xoaHoanDen = DateTime.Now.AddSeconds(ex.Message == "PEER_FLOOD" ? 3600 : Math.Max(ex.X, 30));
                }
                catch (RpcException ex) when (ex.Code == 401)
                {
                    _tg.BoClient(); _tg.DatTrangThai("Disconnected", "Phiên Telegram bị huỷ (" + ex.Message + ") — đăng nhập lại.");
                    return 60;
                }
            }

            // bản 8: gửi bù mọi thông báo / tin nhắn đang có (gộp mỗi người vài tin) — một lần mỗi yêu cầu
            if (c.GuiBuYeuCau != null)
            {
                using var gb = new SqlCommand("dbo.sp_HT_Telegram_GuiBu", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
                gb.ExecuteNonQuery();
            }
            if ((DateTime.Now - _layLuc).TotalSeconds >= 20)
            {
                _layLuc = DateTime.Now;
                using var cmd = new SqlCommand("dbo.sp_HT_Telegram_LayViec", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.ExecuteScalar();
            }
            if ((DateTime.Now - _donLuc).TotalHours >= 24)
            {
                _donLuc = DateTime.Now;
                TelegramKetNoi.Chay(cn, "DELETE TOP (5000) dbo.HT_TELEGRAM_HANGDOI WHERE NgayTao < DATEADD(DAY, -90, GETDATE()) AND TrangThai IN ('DAGUI', 'BOQUA', 'LOI') AND NOT (XoaYeuCauLuc IS NOT NULL AND XoaLuc IS NULL)");
            }

            // bản 10: ai đã đọc tin trước thì nhận tin tiếp ngay (không phải chờ hết ChoDocPhut phút)
            if ((DateTime.Now - _docLuc).TotalSeconds >= 15)
            {
                _docLuc = DateTime.Now;
                try { await KiemDaDoc(cn, c); }
                catch (RpcException ex) when (ex.Code == 420 || ex.Code == 401 || ex.Message == "PEER_FLOOD") { _docLuc = DateTime.Now.AddMinutes(2); }
            }
            var lo = TelegramKetNoi.Ds(cn, "EXEC dbo.sp_HT_Telegram_NhanViec @May = @m, @SoLuong = @n", ("@m", _may), ("@n", Math.Min(10, c.SoTinPhut)));
            if (lo.Count == 0)
            {
                try { await TuDongBo(cn, c); }
                catch (RpcException ex) when (ex.Code == 420 || ex.Message == "PEER_FLOOD")
                {
                    var giay = ex.Message == "PEER_FLOOD" ? 3600 : Math.Max(ex.X, 30);
                    _dongBoLuc = DateTime.Now.AddSeconds(giay);   // chỉ hoãn tự đồng bộ, không dừng gửi tin
                }
                return 10;
            }
            var cl = await _tg.LayClient(c);
            if (cl == null) { TraLai(cn, lo.Select(x => Convert.ToInt64(x["Id"])), 120, "Chưa có phiên Telegram hợp lệ"); return 60; }

            var gian = TimeSpan.FromMilliseconds(Math.Max(1000, 60000 / c.SoTinPhut));
            try { NapDuAn(cn); } catch { }
            foreach (var x in lo) { x["Title"] = AnDuAn(Convert.ToString(x["Title"])); x["Body"] = AnDuAn(Convert.ToString(x["Body"])); }
            // bản 10: mỗi người một tin — nhiều thông báo thường của cùng người (tối đa SoMucMoiTin, SP đã chọn) gộp thành một tin + «Còn tiếp…»
            var nhom = lo.GroupBy(x => (x["RecipientUserId"] as Guid?)?.ToString() ?? "x" + Convert.ToString(x["Id"])).Select(g => g.ToList()).ToList();
            for (int i = 0; i < nhom.Count; i++)
            {
                stop.ThrowIfCancellationRequested();
                var ds = nhom[i]; var d = ds[0]; var id = Convert.ToInt64(d["Id"]);
                var idDs = string.Join(",", ds.Select(x => Convert.ToInt64(x["Id"])));
                try
                {
                    var kq = await Gui(cn, cl, c, d, ds);
                    if (kq.boQua != null) TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TELEGRAM_HANGDOI SET TrangThai = 'BOQUA', Loi = @l, GuiLuc = GETDATE() WHERE Id IN (SELECT CAST(value AS bigint) FROM STRING_SPLIT(@ds, ','))", ("@l", Cat(kq.boQua, 1000)), ("@ds", idDs));
                    else
                    {
                        TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TELEGRAM_HANGDOI SET TrangThai = 'DAGUI', GuiToi = @g, TelegramMsgId = @mid, Loi = NULL, GuiLuc = GETDATE() WHERE Id IN (SELECT CAST(value AS bigint) FROM STRING_SPLIT(@ds, ','))", ("@g", kq.guiToi), ("@mid", kq.msgId), ("@ds", idDs));
                        if (Convert.ToString(d["Nguon"]) != "THU" && d["RecipientUserId"] is Guid ng && kq.msgId != null)
                            TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET NhipMsgId = @mid, NhipLuc = GETDATE(), NhipDaDoc = 0 WHERE TaiKhoanId = @t", ("@mid", kq.msgId), ("@t", ng));
                    }
                    if (kq.boQua == null) await Task.Delay(gian, stop);
                }
                catch (RpcException ex) when (ex.Code == 420 || ex.Message is "PEER_FLOOD" or "FLOOD_PREMIUM_WAIT")
                {
                    var giay = ex.Message == "PEER_FLOOD" ? 3600 : Math.Max(ex.X, 30);
                    TraLai(cn, nhom.Skip(i).SelectMany(g => g).Select(x => Convert.ToInt64(x["Id"])), giay, "Telegram giới hạn tốc độ: " + TelegramKetNoi.MoTaLoi(ex), true);
                    if (giay > 60) TelegramKetNoi.Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET TamDungDen = DATEADD(SECOND, @s, GETDATE()), LoiCuoi = @l WHERE Id = 1", ("@s", giay), ("@l", "Tạm dừng do giới hạn tốc độ: " + TelegramKetNoi.MoTaLoi(ex)));
                    return Math.Min(giay, 300);
                }
                catch (RpcException ex) when (ex.Code == 401)
                {
                    _tg.BoClient(); _tg.DatTrangThai("Disconnected", "Phiên Telegram bị huỷ (" + ex.Message + ") — đăng nhập lại.");
                    TraLai(cn, nhom.Skip(i).SelectMany(g => g).Select(x => Convert.ToInt64(x["Id"])), 300, "Phiên Telegram bị huỷ", true);
                    return 60;
                }
                catch (Exception ex)
                {
                    var lan = Convert.ToInt32(d["SoLanThu"]); var loi = ex is RpcException r ? TelegramKetNoi.MoTaLoi(r) : ex.Message;
                    if (lan >= 5) TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TELEGRAM_HANGDOI SET TrangThai = 'LOI', Loi = @l WHERE Id IN (SELECT CAST(value AS bigint) FROM STRING_SPLIT(@ds, ','))", ("@l", Cat(loi, 1000)), ("@ds", idDs));
                    else TraLai(cn, ds.Select(x => Convert.ToInt64(x["Id"])), 60 * (1 << lan), loi);
                }
            }
            return 3;
        }

        /// <summary>Bản 10: hỏi Telegram người nhận đã đọc tin cuối chưa (read_outbox_max_id của hội thoại) — chỉ người còn tin chờ và đang trong thời gian chờ đọc.</summary>
        private async Task KiemDaDoc(SqlConnection cn, TelegramKetNoi.CauHinh c)
        {
            var ds = TelegramKetNoi.Ds(cn, @"SELECT TOP 50 lk.TaiKhoanId, lk.TelegramUserId, lk.TelegramAccessHash, lk.NhipMsgId FROM dbo.HT_TAIKHOAN_TELEGRAM lk
                WHERE lk.NhipDaDoc = 0 AND lk.NhipMsgId IS NOT NULL AND lk.TelegramUserId IS NOT NULL AND lk.TelegramAccessHash IS NOT NULL AND lk.NhipLuc > DATEADD(MINUTE, -@p, GETDATE())
                  AND EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.RecipientUserId = lk.TaiKhoanId AND q.TrangThai = 'CHO')", ("@p", c.ChoDocPhut));
            if (ds.Count == 0) return;
            var cl = await _tg.LayClient(c); if (cl == null) return;
            var kq = await cl.Messages_GetPeerDialogs(ds.Select(x => (InputDialogPeerBase)new InputDialogPeer { peer = new InputPeerUser(Convert.ToInt64(x["TelegramUserId"]), Convert.ToInt64(x["TelegramAccessHash"])) }).ToArray());
            var doc = new Dictionary<long, int>();
            foreach (var dl in kq.dialogs.OfType<Dialog>()) if (dl.peer is PeerUser pu) doc[pu.user_id] = dl.read_outbox_max_id;
            foreach (var x in ds)
                if (doc.TryGetValue(Convert.ToInt64(x["TelegramUserId"]), out var den) && den >= Convert.ToInt64(x["NhipMsgId"]))
                    TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET NhipDaDoc = 1 WHERE TaiKhoanId = @t AND NhipMsgId = @m", ("@t", x["TaiKhoanId"]), ("@m", x["NhipMsgId"]));
        }

        private static void TraLai(SqlConnection cn, IEnumerable<long> ids, int giay, string loi, bool khongTinhLan = false)
        {
            var ds = string.Join(",", ids); if (ds == "") return;
            TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TELEGRAM_HANGDOI SET TrangThai = 'CHO', ThuLaiLuc = DATEADD(SECOND, @s, GETDATE()), Loi = @l" + (khongTinhLan ? ", SoLanThu = CASE WHEN SoLanThu > 0 THEN SoLanThu - 1 ELSE 0 END" : "")
                + " WHERE Id IN (SELECT CAST(value AS bigint) FROM STRING_SPLIT(@ds, ','))", ("@s", giay), ("@l", Cat(loi, 1000)), ("@ds", ds));
        }

        /// <summary>Đường dẫn mở SmartBee: chỉ http(s) hoặc đường dẫn trong trang («/…»), còn lại về trang chủ.</summary>
        public static string Link(string? url, string? appUrl)
        {
            var goc = (appUrl ?? "").Trim().TrimEnd('/'); if (goc == "") goc = "https://smart.sjob.vn";
            var u = (url ?? "").Trim();
            if (u.StartsWith("https://", StringComparison.OrdinalIgnoreCase) || u.StartsWith("http://", StringComparison.OrdinalIgnoreCase)) return u;
            if (u.StartsWith("/") && !u.StartsWith("//")) return goc + u;
            if (u.StartsWith("#") || u == "") return goc + "/Home/Index" + u;
            return goc + "/" + u.TrimStart('/');
        }

        /// <summary>Soạn tin có định dạng: chữ thường + danh sách entity (đậm, link gắn chữ) — offset tính theo UTF-16 như Telegram.</summary>
        public sealed class Tin
        {
            private readonly StringBuilder _sb = new(); private readonly List<MessageEntity> _e = new();
            public int Dai => _sb.Length;
            public Tin Chu(string? t) { _sb.Append(t ?? ""); return this; }
            public Tin Dam(string? t) { t ??= ""; if (t.Length > 0) _e.Add(new MessageEntityBold { offset = _sb.Length, length = t.Length }); _sb.Append(t); return this; }
            public Tin Lien(string nhan, string url) { _e.Add(new MessageEntityTextUrl { offset = _sb.Length, length = nhan.Length, url = url }); _sb.Append(nhan); return this; }
            public string Text => _sb.ToString(); public MessageEntity[] Ent => _e.ToArray();
        }

        /// <summary>Một thông báo: tiêu đề đậm, người gửi (chỉ tên Telegram / tên đăng nhập — không họ tên, biệt danh), nội dung, link «Xem chi tiết trên SmartBee».</summary>
        public static Tin SoanTin(string? nguon, string? tieuDe, string? noiDung, string? url, string? nguoiGui, string? appUrl)
        {
            var t = new Tin();
            t.Chu(nguon == "CHAT" ? "💬 " : "🔔 ").Dam(Cat((tieuDe ?? "").Trim(), 500));
            if (!string.IsNullOrWhiteSpace(nguoiGui)) t.Chu("\nNgười gửi: ").Chu(Cat(nguoiGui.Trim(), 100));
            var nd = TomTat(noiDung, 200);   // bản 12: chỉ ghi tóm tắt (một đoạn ngắn), chi tiết xem trên SmartBee
            if (nd != "") t.Chu("\n\n").Chu(nd);
            t.Chu("\n\n").Lien("👉 Xem chi tiết trên SmartBee", Link(url, appUrl));
            return t;
        }

        /// <summary>Bản 12: tóm tắt — gộp dòng, cắt theo câu / từ trong n ký tự, thêm «…».</summary>
        public static string TomTat(string? s, int n)
        {
            var t = System.Text.RegularExpressions.Regex.Replace((s ?? "").Replace("\r", " ").Replace("\n", " "), @"\s+", " ").Trim();
            if (t.Length <= n) return t;
            var cat = t[..n]; var cau = cat.LastIndexOfAny(new[] { '.', '!', '?', ';' });
            if (cau >= n / 2) return cat[..(cau + 1)] + " …";
            var tu = cat.LastIndexOf(' ');
            return (tu >= n / 2 ? cat[..tu] : cat).TrimEnd(',', ' ', ':', '-') + "…";
        }

        /// <summary>Bản 8 — tin gộp gửi bù: danh sách mục (JSON [{T,N,U,L,G}]) mỗi mục có link riêng. Dài quá 4000 ký tự thì rút gọn nội dung.</summary>
        public static Tin SoanGop(string? tieuDe, string? json, string? appUrl, int conLai = 0)
        {
            List<Dictionary<string, string?>> ds;
            try { ds = Newtonsoft.Json.JsonConvert.DeserializeObject<List<Dictionary<string, string?>>>(json ?? "[]") ?? new(); } catch { ds = new(); }
            return SoanGop(tieuDe, ds, appUrl, conLai);
        }

        /// <summary>Bản 10: dòng cuối «Còn tiếp…» — tin tiếp theo đến khi người nhận đọc tin này (hoặc sau ChoDocPhut phút).</summary>
        public static void ThemConTiep(Tin t, int conLai, string? appUrl)
        {
            if (conLai <= 0) return;
            t.Chu("\n\n").Lien("⏬ Còn tiếp " + conLai + " thông báo…", Link("/Home/Index", appUrl)).Chu("\n(đọc tin này là tin tiếp theo sẽ đến)");
        }

        public static Tin SoanGop(string? tieuDe, List<Dictionary<string, string?>> ds, string? appUrl, int conLai = 0)
        {
            foreach (var (nd, tde) in new[] { (120, 200), (60, 150), (0, 120) })
            {
                var t = new Tin();
                t.Chu("📬 ").Dam(Cat((tieuDe ?? "").Trim(), 200));
                int i = 0;
                foreach (var x in ds)
                {
                    i++;
                    x.TryGetValue("T", out var T); x.TryGetValue("N", out var N); x.TryGetValue("U", out var U); x.TryGetValue("L", out var L); x.TryGetValue("G", out var G);
                    t.Chu("\n\n" + i + ". ").Dam(Cat((T ?? "").Trim(), tde));
                    var n = TomTat(N, nd > 0 ? nd : 1);
                    if (nd > 0 && n != "") t.Chu("\n" + n);
                    var dong = new List<string>();
                    if (DateTime.TryParse(L, out var luc)) dong.Add("🕘 " + luc.ToString("HH:mm dd/MM"));
                    if (!string.IsNullOrWhiteSpace(G)) dong.Add("Người gửi: " + Cat(G!.Trim(), 100));
                    t.Chu("\n" + (dong.Count > 0 ? string.Join(" · ", dong) + " · " : "")).Lien("Xem chi tiết trên SmartBee", Link(U, appUrl));
                }
                t.Chu("\n\n").Lien("👉 Mở SmartBee", Link("/Home/Index", appUrl));
                ThemConTiep(t, conLai, appUrl);
                if (t.Dai <= 4000 || nd == 0) return t;
            }
            var r = new Tin().Chu("📬 ").Dam(tieuDe ?? "").Chu("\n\n").Lien("👉 Xem trên SmartBee", Link("/Home/Index", appUrl));
            ThemConTiep(r, conLai, appUrl); return r;
        }

        /// <summary>Tra tài khoản Telegram của một người (tên Telegram → số điện thoại → nhập danh bạ), ghi kết quả vào bảng phụ HT_TAIKHOAN_TELEGRAM.</summary>
        private static async Task<(User? u, string? loi)> TraNguoi(SqlConnection cn, WTelegram.Client cl, Guid nguoi, string? tenTg, string? phone, string? hoTen, string? userName)
        {
            // 14/12: chỉ đồng bộ danh bạ Telegram cho người có hồ sơ ThongTinNhanSu — không có thì không tra, không thêm vào danh bạ
            if (!TelegramKetNoi.Ds(cn, @"SELECT TOP 1 1 x FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON ISNULL(n.IsDeleted, 0) = 0
                    AND (n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName))) WHERE t.Id = @t", ("@t", nguoi)).Any())
            {
                const string khong = "Không có hồ sơ nhân sự (ThongTinNhanSu) — không đồng bộ danh bạ Telegram";
                TelegramKetNoi.Chay(cn, @"IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE TaiKhoanId = @t) INSERT dbo.HT_TAIKHOAN_TELEGRAM (TaiKhoanId) VALUES (@t);
                    UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET LoiDongBo = @l, DongBoLuc = GETDATE() WHERE TaiKhoanId = @t", ("@t", nguoi), ("@l", khong));
                return (null, khong);
            }
            var ten = TelegramKetNoi.ChuanTen(tenTg); var sdt = TelegramKetNoi.ChuanSdt(phone);
            User? u = null; string? loiTim = null;
            if (ten != "")
            {
                try { u = (await cl.Contacts_ResolveUsername(ten)).User; if (u == null) loiTim = "@" + ten + " không phải tài khoản người dùng"; }
                catch (RpcException ex) when (ex.Code != 420 && ex.Code != 401) { loiTim = "Không tìm thấy @" + ten + " (" + ex.Message + ")"; }
            }
            if (u == null && sdt != "")
            {
                try { u = (await cl.Contacts_ResolvePhone(sdt)).User; }
                catch (RpcException ex) when (ex.Code != 420 && ex.Code != 401) { loiTim = (loiTim == null ? "" : loiTim + "; ") + "Số " + sdt + ": " + ex.Message; }
                if (u == null)
                {
                    try
                    {
                        var ht = string.IsNullOrWhiteSpace(hoTen) ? (string.IsNullOrWhiteSpace(userName) ? "SmartBee" : userName!) : hoTen!;
                        var imp = await cl.Contacts_ImportContacts(new InputContact[] { new InputPhoneContact { client_id = 1, phone = sdt, first_name = Cat(ht, 60), last_name = "" } });
                        u = imp.users.Values.OfType<User>().FirstOrDefault();
                        if (u == null) loiTim = (loiTim == null ? "" : loiTim + "; ") + "Số " + sdt + " chưa dùng Telegram hoặc chặn tìm theo số";
                    }
                    catch (RpcException ex) when (ex.Code != 420 && ex.Code != 401) { loiTim = (loiTim == null ? "" : loiTim + "; ") + "Nhập danh bạ " + sdt + ": " + ex.Message; }
                }
            }
            else if (u == null && ten == "") loiTim = "Chưa có tên Telegram hoặc số điện thoại";
            // ghi lại kết quả đồng bộ danh bạ (bảng phụ, không đụng TAIKHOAN)
            TelegramKetNoi.Chay(cn, @"IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE TaiKhoanId = @t) INSERT dbo.HT_TAIKHOAN_TELEGRAM (TaiKhoanId) VALUES (@t);
                UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET TelegramUserId = @uid, TelegramAccessHash = @ah, IsTelegramContactSynced = @ok, LoiDongBo = @l, DongBoLuc = GETDATE(),
                    TelegramTen = CASE WHEN @ok = 1 THEN @ten ELSE TelegramTen END, TelegramTenLuc = CASE WHEN @ok = 1 THEN GETDATE() ELSE TelegramTenLuc END WHERE TaiKhoanId = @t",
                ("@t", nguoi), ("@uid", u?.id), ("@ah", u?.access_hash), ("@ok", u != null), ("@l", u != null ? null : Cat(loiTim, 500)), ("@ten", Cat(u?.MainUsername, 100)));
            return (u, u != null ? null : loiTim);
        }

        /// <summary>Nhân viên nghỉ việc (bản 3, chủ dự án 13/12): SQL khoá + bỏ tin chờ; ở đây xoá TOÀN BỘ lịch sử tin nhắn hai bên (revoke) + gỡ khỏi danh bạ tài khoản gửi.</summary>
        private async Task KhoaNghiViec(SqlConnection cn, TelegramKetNoi.CauHinh c)
        {
            var ds = TelegramKetNoi.Ds(cn, "EXEC dbo.sp_HT_Telegram_KhoaNghiViec @SoLuong = 5");
            if (ds.Count == 0) return;
            var cl = await _tg.LayClient(c); if (cl == null) return;
            foreach (var d in ds)
            {
                var t = (Guid)d["TaiKhoanId"]!; var uid = Convert.ToInt64(d["TelegramUserId"]); var ah = Convert.ToInt64(d["TelegramAccessHash"]);
                string? loi = null;
                try
                {
                    await XoaHoiThoai(cl, uid, ah);
                    try { await cl.Contacts_DeleteContacts(new InputUserBase[] { new InputUser(uid, ah) }); } catch (RpcException) { }
                }
                catch (RpcException ex) when (ex.Code == 420 || ex.Code == 401) { throw; }
                catch (RpcException ex) when (ex.Message is "PEER_ID_INVALID" or "INPUT_USER_DEACTIVATED" or "USER_DEACTIVATED") { loi = "Không còn hội thoại để xoá (" + ex.Message + ")"; }
                catch (Exception ex)
                {
                    TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET XoaLichSuLoi = @l WHERE TaiKhoanId = @t", ("@l", Cat("Xoá lịch sử lỗi, sẽ thử lại: " + ex.Message, 500)), ("@t", t));
                    continue;
                }
                TelegramKetNoi.Chay(cn, @"UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET XoaLichSuLuc = GETDATE(), XoaLichSuLoi = @l,
                        TelegramUserId = NULL, TelegramAccessHash = NULL, IsTelegramContactSynced = 0 WHERE TaiKhoanId = @t;
                    UPDATE dbo.HT_TELEGRAM_HANGDOI SET XoaLuc = GETDATE(), XoaNguoi = ISNULL(XoaNguoi, 'he-thong:nghiviec') WHERE RecipientUserId = @t AND TrangThai = 'DAGUI' AND XoaLuc IS NULL", ("@l", loi), ("@t", t));
                await Task.Delay(1500);
            }
        }

        /// <summary>Bản 9 (chủ dự án 13/12): đồng bộ danh bạ tài khoản Telegram công ty về HT_TELEGRAM_DANHBA để quản trị gắn vào nhân sự;
        /// liên hệ đã gắn cập nhật lại AccessHash / @username vào HT_TAIKHOAN_TELEGRAM (nhắn thẳng theo tài khoản, không qua số điện thoại).</summary>
        private async Task DongBoDanhBa(SqlConnection cn, TelegramKetNoi.CauHinh c)
        {
            var cl = await _tg.LayClient(c); if (cl == null) return;
            Contacts_Contacts? dsc;
            try { dsc = await cl.Contacts_GetContacts(0); }
            catch (RpcException ex) when (ex.Code != 420 && ex.Code != 401)
            {
                TelegramKetNoi.Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET DanhBaLuc = GETDATE(), DanhBaYeuCau = NULL, DanhBaKetQua = @l WHERE Id = 1", ("@l", Cat("Đọc danh bạ lỗi: " + ex.Message, 300)));
                return;
            }
            if (dsc?.users == null) { TelegramKetNoi.Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET DanhBaLuc = GETDATE(), DanhBaYeuCau = NULL WHERE Id = 1"); return; }
            var ds = dsc.users.Values.OfType<User>().Where(u => !u.IsBot && (u.flags & User.Flags.self) == 0).Select(u => new
            {
                Id = u.id, Ah = u.access_hash, Ten = Cat(u.MainUsername, 100), Ht = Cat((u.first_name + " " + u.last_name).Trim(), 200),
                Sdt = string.IsNullOrEmpty(u.phone) ? null : Cat("+" + u.phone.TrimStart('+'), 30)
            }).ToList();
            var json = Newtonsoft.Json.JsonConvert.SerializeObject(ds);
            TelegramKetNoi.Chay(cn, @"
                DECLARE @d TABLE (Id bigint PRIMARY KEY, Ah bigint, Ten nvarchar(100), Ht nvarchar(200), Sdt nvarchar(30));
                INSERT @d SELECT Id, Ah, NULLIF(Ten, N''), NULLIF(Ht, N''), Sdt FROM OPENJSON(@j) WITH (Id bigint, Ah bigint, Ten nvarchar(100), Ht nvarchar(200), Sdt nvarchar(30));
                MERGE dbo.HT_TELEGRAM_DANHBA AS t USING @d AS s ON t.TelegramUserId = s.Id
                WHEN MATCHED THEN UPDATE SET TelegramAccessHash = s.Ah, TelegramTen = s.Ten, TenDanhBa = s.Ht, SoDienThoai = s.Sdt, ConTrongDanhBa = 1, CapNhatLuc = GETDATE()
                WHEN NOT MATCHED THEN INSERT (TelegramUserId, TelegramAccessHash, TelegramTen, TenDanhBa, SoDienThoai, CapNhatLuc) VALUES (s.Id, s.Ah, s.Ten, s.Ht, s.Sdt, GETDATE());
                UPDATE dbo.HT_TELEGRAM_DANHBA SET ConTrongDanhBa = 0 WHERE ConTrongDanhBa = 1 AND TelegramUserId NOT IN (SELECT Id FROM @d);
                -- đã gắn: làm mới AccessHash + @username (người đổi tên Telegram vẫn nhắn được)
                UPDATE lk SET TelegramAccessHash = s.Ah, TelegramTen = s.Ten, TelegramTenLuc = GETDATE()
                FROM dbo.HT_TAIKHOAN_TELEGRAM lk JOIN @d s ON s.Id = lk.TelegramUserId WHERE ISNULL(lk.DaKhoa, 0) = 0;
                UPDATE dbo.SYS_TELEGRAM_CONFIG SET DanhBaLuc = GETDATE(), DanhBaYeuCau = NULL,
                    DanhBaKetQua = CAST((SELECT COUNT(*) FROM @d) AS nvarchar(10)) + N' liên hệ trong danh bạ, '
                        + CAST((SELECT COUNT(*) FROM dbo.HT_TELEGRAM_DANHBA WHERE ConTrongDanhBa = 1 AND TaiKhoanId IS NOT NULL) AS nvarchar(10)) + N' đã gắn nhân sự' WHERE Id = 1;", ("@j", json));
        }

        /// <summary>Xoá toàn bộ hội thoại 1-1 với một người ở CẢ HAI BÊN (revoke). Telegram xoá từng phần → gọi đến khi offset = 0.</summary>
        private static async Task XoaHoiThoai(WTelegram.Client cl, long uid, long ah)
        {
            var peer = new InputPeerUser(uid, ah);
            for (int vong = 0; vong < 50; vong++)
            {
                var kq = await cl.Messages_DeleteHistory(peer, 0, revoke: true);
                if (kq == null || kq.offset <= 0) break;
            }
        }

        /// <summary>Bản 6 (chủ dự án 13/12): quản trị xoá bất cứ lúc nào tin 1-1 tự động — từng tin (Messages_DeleteMessages revoke) hoặc toàn bộ lịch sử với một người.</summary>
        private async Task XoaTheoYeuCau(SqlConnection cn, TelegramKetNoi.CauHinh c)
        {
            // bản 7: tin đã gửi quá N ngày tự đánh dấu xoá hai bên — N riêng từng người (ngoại lệ) nếu có, không thì cấu hình chung (mặc định 5); 0 = không tự xoá
            TelegramKetNoi.Chay(cn, @"UPDATE TOP (200) q SET XoaYeuCauLuc = GETDATE(), XoaNguoi = 'he-thong:tuxoa'
                FROM dbo.HT_TELEGRAM_HANGDOI q LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM lk ON lk.TaiKhoanId = q.RecipientUserId
                WHERE q.TrangThai = 'DAGUI' AND q.TelegramMsgId IS NOT NULL AND q.XoaLuc IS NULL AND q.XoaYeuCauLuc IS NULL
                  AND ISNULL(lk.TuXoaSauNgay, @d) > 0 AND q.GuiLuc < DATEADD(DAY, -ISNULL(lk.TuXoaSauNgay, @d), GETDATE())", ("@d", c.TuXoaSauNgay));
            var tin = TelegramKetNoi.Ds(cn, "SELECT TOP 100 Id, TelegramMsgId FROM dbo.HT_TELEGRAM_HANGDOI WHERE XoaYeuCauLuc IS NOT NULL AND XoaLuc IS NULL AND TelegramMsgId IS NOT NULL ORDER BY XoaYeuCauLuc");
            var nguoi = TelegramKetNoi.Ds(cn, "SELECT TOP 5 TaiKhoanId, TelegramUserId, TelegramAccessHash FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE XoaLichSuYeuCau IS NOT NULL ORDER BY XoaLichSuYeuCau");
            if (tin.Count == 0 && nguoi.Count == 0) return;
            var cl = await _tg.LayClient(c); if (cl == null) return;
            if (tin.Count > 0)
            {
                var ids = string.Join(",", tin.Select(x => Convert.ToInt64(x["Id"])));
                string? loi = null;
                try { await cl.Messages_DeleteMessages(tin.Select(x => (int)Convert.ToInt64(x["TelegramMsgId"])).ToArray(), revoke: true); }
                catch (RpcException ex) when (ex.Code == 420 || ex.Code == 401) { throw; }
                catch (RpcException ex) { loi = "Telegram: " + ex.Message; }
                TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TELEGRAM_HANGDOI SET XoaLuc = GETDATE(), XoaLoi = @l WHERE Id IN (SELECT CAST(value AS bigint) FROM STRING_SPLIT(@ids, ','))", ("@l", loi), ("@ids", ids));
            }
            foreach (var d in nguoi)
            {
                var t = (Guid)d["TaiKhoanId"]!; string? loi = null;
                if (d["TelegramUserId"] is long uid && d["TelegramAccessHash"] is long ah)
                {
                    try { await XoaHoiThoai(cl, uid, ah); }
                    catch (RpcException ex) when (ex.Code == 420 || ex.Code == 401) { throw; }
                    catch (RpcException ex) { loi = "Telegram: " + ex.Message; }
                }
                else
                {
                    // chưa có liên kết (UserId) → xoá theo từng tin đã gửi của người này
                    var cu = TelegramKetNoi.Ds(cn, "SELECT TelegramMsgId FROM dbo.HT_TELEGRAM_HANGDOI WHERE RecipientUserId = @t AND TrangThai = 'DAGUI' AND XoaLuc IS NULL AND TelegramMsgId IS NOT NULL", ("@t", t));
                    if (cu.Count > 0)
                        try { await cl.Messages_DeleteMessages(cu.Select(x => (int)Convert.ToInt64(x["TelegramMsgId"])).ToArray(), revoke: true); }
                        catch (RpcException ex) when (ex.Code == 420 || ex.Code == 401) { throw; }
                        catch (RpcException ex) { loi = "Telegram: " + ex.Message; }
                }
                TelegramKetNoi.Chay(cn, @"UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET XoaLichSuYeuCau = NULL, XoaLichSuLuc = GETDATE(), XoaLichSuLoi = @l WHERE TaiKhoanId = @t;
                    UPDATE dbo.HT_TELEGRAM_HANGDOI SET XoaLuc = GETDATE(), XoaLoi = @l, XoaNguoi = ISNULL(XoaNguoi, (SELECT XoaLichSuNguoi FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE TaiKhoanId = @t))
                        WHERE RecipientUserId = @t AND TrangThai = 'DAGUI' AND XoaLuc IS NULL", ("@l", loi), ("@t", t));
                await Task.Delay(1000);
            }
        }

        /// <summary>Tự đồng bộ danh bạ nền (quản trị bật «Tự đồng bộ»): mỗi lần 1 người chưa tìm thấy — chưa tra bao giờ trước, người tra hỏng thì 7 ngày tra lại.</summary>
        private async Task TuDongBo(SqlConnection cn, TelegramKetNoi.CauHinh c)
        {
            if (!c.TuDongBo || (DateTime.Now - _dongBoLuc).TotalSeconds < 120) return;
            _dongBoLuc = DateTime.Now;
            var d = TelegramKetNoi.Ds(cn, @"SELECT TOP 1 t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, COALESCE(NULLIF(lk.TelegramUsername, N''), NULLIF(ht.TelegramUsername, N'')) TelegramUsername,   -- 14/12: thiếu thì tên Telegram ở hồ sơ
                    COALESCE(NULLIF(lk.TelegramPhone, N''), NULLIF(ns.SoDienThoai, N'')) Phone
                FROM dbo.TAIKHOAN t
                OUTER APPLY (SELECT TOP 1 n.Id, n.SoDienThoai FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND (n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName))) ORDER BY CASE WHEN n.Id = t.NhanSuId THEN 0 ELSE 1 END) ns   -- số mặc định = SĐT hồ sơ ThongTinNhanSu (NhanSuId, thiếu thì mã NV), KHÔNG lấy TAIKHOAN.SoDienThoai
                LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM lk ON lk.TaiKhoanId = t.Id
                LEFT JOIN dbo.HR_NHANSU_TELEGRAM ht ON ht.NhanSuId = ns.Id
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND ISNULL(lk.NhanThongBao, 1) = 1 AND ISNULL(lk.DaKhoa, 0) = 0 AND ISNULL(lk.IsTelegramContactSynced, 0) = 0
                  AND t.Id IN (SELECT TaiKhoanId FROM dbo.fn_HT_Telegram_DuocGui())   -- bản 11: chỉ tra Telegram người admin đã chọn gửi
                  AND ns.Id IS NOT NULL   -- 14/12: chỉ người có hồ sơ ThongTinNhanSu mới đồng bộ danh bạ
                  AND (t.NhanSuId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(t.NhanSuId, CAST(GETDATE() AS date), CAST(GETDATE() AS date)) f WHERE f.CoLam = 0))   -- chỉ người đang đi làm
                  AND (lk.DongBoLuc IS NULL OR lk.DongBoLuc < DATEADD(DAY, -7, GETDATE()))
                  AND COALESCE(NULLIF(lk.TelegramUsername, N''), NULLIF(ht.TelegramUsername, N''), NULLIF(lk.TelegramPhone, N''), NULLIF(ns.SoDienThoai, N'')) IS NOT NULL
                ORDER BY CASE WHEN lk.DongBoLuc IS NULL THEN 0 ELSE 1 END, lk.DongBoLuc, t.NgayTao").FirstOrDefault();
            if (d == null)
            {
                // bản 8: người đã liên kết nhưng chưa đọc tên Telegram (@username) → đọc lại (dùng hiện «Người gửi»)
                var k = TelegramKetNoi.Ds(cn, "SELECT TOP 1 TaiKhoanId, TelegramUserId, TelegramAccessHash FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE TelegramUserId IS NOT NULL AND TelegramAccessHash IS NOT NULL AND TelegramTenLuc IS NULL AND ISNULL(DaKhoa, 0) = 0").FirstOrDefault();
                if (k == null) return;
                var cl2 = await _tg.LayClient(c); if (cl2 == null) return;
                string? ten = null;
                try { ten = (await cl2.Users_GetUsers(new InputUserBase[] { new InputUser(Convert.ToInt64(k["TelegramUserId"]), Convert.ToInt64(k["TelegramAccessHash"])) })).OfType<User>().FirstOrDefault()?.MainUsername; }
                catch (RpcException ex) when (ex.Code != 420 && ex.Code != 401) { }
                TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET TelegramTen = @ten, TelegramTenLuc = GETDATE() WHERE TaiKhoanId = @t", ("@ten", Cat(ten, 100)), ("@t", k["TaiKhoanId"]));
                return;
            }
            var cl = await _tg.LayClient(c); if (cl == null) return;
            await TraNguoi(cn, cl, (Guid)d["Id"]!, Convert.ToString(d["TelegramUsername"]), Convert.ToString(d["Phone"]), Convert.ToString(d["HoTen"]), Convert.ToString(d["UserName"]));
        }

        /// <summary>Gửi một việc: người đã liên kết (UserId + AccessHash) → tên Telegram → số điện thoại hồ sơ → bỏ qua (không gửi nhóm chung).</summary>
        private async Task<(string? guiToi, long? msgId, string? boQua)> Gui(SqlConnection cn, WTelegram.Client cl, TelegramKetNoi.CauHinh c, Dictionary<string, object?> d, List<Dictionary<string, object?>>? nhom = null)
        {
            var thu = Convert.ToString(d["Nguon"]) == "THU";
            var nguoi = d["RecipientUserId"] as Guid?;
            if (d.TryGetValue("DaKhoa", out var dk) && dk != null && Convert.ToBoolean(dk)) return (null, null, "Nhân viên đã nghỉ — khoá Telegram");
            if (!thu && !Convert.ToBoolean(d["NhanThongBao"])) return (null, null, "Ngoại lệ — quản trị đặt không nhắn người này");
            InputPeer? peer = null; string? loiTim = null;
            if (d["TelegramUserId"] is long uid && d["TelegramAccessHash"] is long ah) peer = new InputPeerUser(uid, ah);
            // tra thất bại trong 24 giờ qua (chưa đổi tên / số — đổi thì LoiDongBo bị xoá) → không tra lại, tránh Telegram khoá số vì tra danh bạ dồn dập
            if (peer == null && nguoi != null && !thu && d.TryGetValue("LoiDongBo", out var ld) && ld != null && d.TryGetValue("DongBoLuc", out var dl) && dl is DateTime dbl && (DateTime.Now - dbl).TotalHours < 24)
                loiTim = Convert.ToString(ld) + " (tra lại sau " + dbl.AddHours(24).ToString("HH:mm dd/MM") + ")";
            else if (peer == null && nguoi != null)
            {
                var (u, loi) = await TraNguoi(cn, cl, nguoi.Value, Convert.ToString(d["TelegramUsername"]), Convert.ToString(d["Phone"]), Convert.ToString(d["HoTen"]), Convert.ToString(d["UserName"]));
                loiTim = loi;
                if (u != null) peer = new InputPeerUser(u.id, u.access_hash);
            }
            var nguon = Convert.ToString(d["Nguon"]);
            var conLai = nguon != "THU" && d.TryGetValue("ConLai", out var cl0) && cl0 != null ? Convert.ToInt32(cl0) : 0;
            Tin tin;
            if (nguon == "GUIBU") tin = SoanGop(Convert.ToString(d["Title"]), Convert.ToString(d["Body"]), c.AppUrl, conLai);
            else if (nhom != null && nhom.Count > 1)   // bản 10: nhiều thông báo cùng người → một tin gộp
                tin = SoanGop(nhom.Count + " thông báo mới trên SmartBee", nhom.Select(x => new Dictionary<string, string?>
                {
                    ["T"] = (Convert.ToString(x["Nguon"]) == "CHAT" ? "💬 " : "") + Convert.ToString(x["Title"]), ["N"] = Convert.ToString(x["Body"]), ["U"] = Convert.ToString(x["ActionUrl"]),
                    ["L"] = x["NgayTao"] is DateTime nt ? nt.ToString("yyyy-MM-dd HH:mm") : null, ["G"] = x.TryGetValue("NguoiGui", out var g0) ? Convert.ToString(g0) : null
                }).ToList(), c.AppUrl, conLai);
            else { tin = SoanTin(nguon, Convert.ToString(d["Title"]), Convert.ToString(d["Body"]), Convert.ToString(d["ActionUrl"]), d.TryGetValue("NguoiGui", out var ng) ? Convert.ToString(ng) : null, c.AppUrl); ThemConTiep(tin, conLai, c.AppUrl); }
            if (peer != null)
            {
                try { var m = await cl.SendMessageAsync(peer, tin.Text, entities: tin.Ent, preview: WTelegram.Client.LinkPreview.Disabled); return ("USER", m?.id, null); }
                catch (RpcException ex) when (ex.Message is "PEER_ID_INVALID" or "USER_IS_BLOCKED" or "INPUT_USER_DEACTIVATED" or "USER_DEACTIVATED")
                {
                    loiTim = "Gửi 1-1 lỗi: " + ex.Message;
                    if (nguoi != null) TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET TelegramUserId = NULL, TelegramAccessHash = NULL, IsTelegramContactSynced = 0, LoiDongBo = @l WHERE TaiKhoanId = @t", ("@l", loiTim), ("@t", nguoi));
                }
            }
            // nguyên tắc chủ dự án 13/12: thông báo của ai chỉ nhắn riêng người đó — KHÔNG gửi vào nhóm chung; không tìm được thì bỏ qua + ghi nhật ký
            return (null, null, Cat(loiTim ?? "Chưa liên kết Telegram", 1000));
        }
    }
}
