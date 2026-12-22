using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Concurrent;
using System.Linq;
using System.Net.Http;
using System.Text;

namespace REPONSITORY.HETHONG
{
    // ===== BẢN QUYỀN KIỂM TRỰC TIẾP TỪ GOOGLE APPS SCRIPT — STATELESS / ZERO-STORAGE (06/12/2026) =====
    // Ghi chú: DOCUMENTS/ClaudeMemory/banquyen-appsscript-0612.md · hợp đồng API Apps Script: DOCUMENTS/HeThong/BanQuyen_AppsScript_06-12.md
    //  - KHÔNG lưu SecretKey, KHÔNG lưu LicenseKey, KHÔNG có bảng/khoá DB, KHÔNG ghi ổ đĩa: mỗi bound hỏi thẳng Google, chỉ nhớ KẾT QUẢ ĐƯỢC PHÉP
    //    trong IMemoryCache (LicenseSettings:CacheMinutes, mặc định 15 phút). Bị từ chối / mất kết nối → KHÔNG nhớ (chỉ chống dồn lệnh 5 giây).
    //  - POST { bound, machine } → Google trả { allowed, status, message, data: { maxUsers, expireDate, customer, plan, … } }.
    //  - bound: tên miền thật → host; IP LAN (192.168.* / 10.* / 172.*) → "host|TÊN MÁY"; bỏ qua hẳn khi Development / localhost / BypassLicenseCheck.
    //  - KHÔNG CẦN CẤU HÌNH GÌ (chủ dự án 06/12: «không điền gì trong appsettings, mọi thứ tự động»): địa chỉ Web App nhúng sẵn ở MAY_CHU_BAN_QUYEN;
    //    CHẶN hay CHỈ CẢNH BÁO do Google quyết: trả "enforce": false → chỉ cảnh báo; true → CHẶN; không trả → PENDING chỉ cảnh báo,
    //    EXPIRED / LOCKED / trạng thái khác → CHẶN. Mất kết nối → dùng giá trị
    //    enforce Google trả lần gần nhất cho bound đó (RAM), chưa từng biết → không chặn.
    //    Khi chặn: FE middleware chuyển về /License/Waiting và BE SercurityFilter từ chối lệnh (license cũ IsCheckLicense / License:Lic đã gỡ 06/12 tối).
    //  - appsettings «LicenseSettings» chỉ là tuỳ chọn ghi đè (ApiUrl / CacheMinutes / BypassLicenseCheck / EnforceLicense) — không bắt buộc.
    //    ENCRYPT.dll vẫn dùng giải mã chuỗi kết nối — KHÔNG gỡ.
    public class LicenseSettings
    {
        /// <summary>URL Web App Apps Script (…/exec) của nhà cung cấp — nhúng sẵn trong mã, không cần cấu hình</summary>
        public const string MAY_CHU_BAN_QUYEN = "https://script.google.com/macros/s/AKfycbyRKLklEStMi7jCtje0xziUYXxDIwGw1ZH4WI1z6ujciArA1vCx8JB3p3RtBnZ5NGq_Pg/exec";
        public string ApiUrl { get; set; } = "";
        public int CacheMinutes { get; set; } = 15;
        public bool BypassLicenseCheck { get; set; }
        /// <summary>null = theo Google Sheet (mặc định); true/false = ghi đè bằng appsettings</summary>
        public bool? EnforceLicense { get; set; }
    }

    public class BanQuyenDanhGia
    {
        public bool Allowed { get; set; }            // Google trả allowed == true
        public string TrangThai { get; set; } = "";  // status Google: ACTIVE | PENDING | EXPIRED | LOCKED … ; nội bộ: BO_QUA | CHUA_CAU_HINH | MAT_KET_NOI
        public string LyDo { get; set; } = "";       // message Google hoặc lỗi kết nối
        public bool BoQua { get; set; }
        public string LyDoBoQua { get; set; } = "";
        public bool Enforce { get; set; }
        public bool? EnforceTuGoogle { get; set; }  // mức chặn Google cho lần này (null = không rõ — lỗi phía script → dùng mức đã biết)
        public bool ChoPhep => BoQua || !Enforce || Allowed;
        public bool HopLe => BoQua || Allowed;
        public string Bound { get; set; } = "";
        public string Host { get; set; } = "";
        public JObject Data { get; set; } = new();
        public int? MaxUsers { get; set; }
        public DateTime? ExpireDate { get; set; }
        public int? ConNgay { get; set; }
        public DateTime LucKiem { get; set; } = DateTime.Now;
        public DateTime? NhoDen { get; set; }        // hết hạn bộ nhớ RAM (chỉ khi Allowed)
        public string CanhBao { get; set; } = "";
        /// <summary>06/12/2026 — chuỗi kết nối riêng (đã giải mã) Google trả trong data.ketNoi («sb1:…», cột KetNoi trên Sheet). KHÔNG BAO GIỜ trả ra FE.</summary>
        [Newtonsoft.Json.JsonIgnore, System.Text.Json.Serialization.JsonIgnore]
        public string? KetNoi { get; set; }
        /// <summary>Ô KetNoi là TÊN chuỗi trong appsettings ConnectionStrings (vd "DatabaseContext1") — mật khẩu không rời máy chủ</summary>
        public string? KetNoiTen { get; set; }
        /// <summary>Ô KetNoi có giá trị nhưng không dùng được (không phải sb1 / sai khoá / không phải chuỗi kết nối)</summary>
        public string? LoiKetNoi { get; set; }
    }

    public interface IBanQuyenService
    {
        LicenseSettings CauHinh();
        BanQuyenDanhGia DanhGia(string? host, bool epHoiLai = false);
        object TrangThai(string? host, bool epHoiLai = false);
        int? GioiHanTaiKhoan(string? host);
    }

    [RegisterClassAsTransient]
    public class BanQuyenService : IBanQuyenService
    {
        private static readonly HttpClient _http = new() { Timeout = TimeSpan.FromSeconds(15), MaxResponseContentBufferSize = 1_000_000 };
        private static readonly ConcurrentDictionary<string, (DateTime Luc, BanQuyenDanhGia Kq)> _tuChoi = new(StringComparer.OrdinalIgnoreCase);
        private static readonly IMemoryCache _ramRieng = new MemoryCache(new MemoryCacheOptions());
        private static readonly ConcurrentDictionary<string, bool> _enforceBiet = new(StringComparer.OrdinalIgnoreCase);   // enforce Google trả gần nhất theo bound
        /// <summary>Có bound nào đang bị Google yêu cầu chặn không (cho lệnh miễn trừ không có bound)</summary>
        public static bool CoDangChan => _enforceBiet.Values.Any(v => v);
        private static volatile string _hostGanNhat = "";   // tên miền người dùng gần nhất (chỉ trong RAM) — cho lệnh BE không kèm X-SB-Host (vd tạo tài khoản)

        private readonly IConfiguration _config; private readonly IHostEnvironment _env; private readonly IEncryptDecrypt _enc;
        private IMemoryCache _ram => _ramRieng;
        public BanQuyenService(IConfiguration config, IHostEnvironment env, IEncryptDecrypt enc) { _config = config; _env = env; _enc = enc; }

        public LicenseSettings CauHinh()
        {
            var s = new LicenseSettings();
            _config.GetSection("LicenseSettings").Bind(s);
            if (s.CacheMinutes <= 0) s.CacheMinutes = 15;
            if (string.IsNullOrWhiteSpace(s.ApiUrl)) s.ApiUrl = LicenseSettings.MAY_CHU_BAN_QUYEN;
            return s;
        }

        public static bool LaLocalhost(string? host) => !string.IsNullOrEmpty(host) && (host.Equals("localhost", StringComparison.OrdinalIgnoreCase) || host.EndsWith(".localhost", StringComparison.OrdinalIgnoreCase) || host == "127.0.0.1" || host == "::1" || host == "[::1]");

        /// <summary>bound: tên miền thật → host; IP LAN 192.168.* / 10.* / 172.* → "host|TÊN MÁY"; không rõ → tên máy</summary>
        public static string BoundTuHost(string? host)
        {
            var h = (host ?? "").Trim().ToLowerInvariant();
            h = h.StartsWith("[") ? h.Trim('[', ']') : h.Split(':')[0];
            if (h == "" || LaLocalhost(h)) return Environment.MachineName;
            if (h.StartsWith("192.168.") || h.StartsWith("10.") || h.StartsWith("172.")) return h + "|" + Environment.MachineName;
            return h;
        }

        private static string G(JToken? o, params string[] ten)
        {
            if (o is not JObject jo) return "";
            foreach (var t in ten)
            {
                var v = jo.GetValue(t, StringComparison.OrdinalIgnoreCase);
                if (v != null && v.Type != JTokenType.Null && v.ToString().Trim() != "") return v.ToString().Trim();
            }
            return "";
        }
        private static DateTime? Ngay(string v)
        {
            if (string.IsNullOrWhiteSpace(v)) return null;
            if (long.TryParse(v, out var so)) return (so > 100_000_000_000 ? DateTimeOffset.FromUnixTimeMilliseconds(so) : DateTimeOffset.FromUnixTimeSeconds(so)).ToLocalTime().DateTime;
            foreach (var f in new[] { "yyyy-MM-dd", "dd/MM/yyyy", "yyyy/MM/dd" })
                if (DateTime.TryParseExact(v, f, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var d)) return d.Date.AddDays(1).AddTicks(-1);
            return DateTimeOffset.TryParse(v, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var o) ? o.LocalDateTime : null;
        }

        /// <summary>Đọc kết quả Google { allowed, status, message, data } (tách riêng để thử được không cần mạng)</summary>
        public static void DocKetQua(BanQuyenDanhGia kq, JObject r)
        {
            var al = G(r, "allowed");
            kq.Allowed = al.Equals("true", StringComparison.OrdinalIgnoreCase) || al == "1";
            kq.TrangThai = G(r, "status").ToUpperInvariant();
            if (kq.TrangThai == "") kq.TrangThai = kq.Allowed ? "ACTIVE" : "PENDING";
            kq.LyDo = G(r, "message");
            kq.Data = r["data"] as JObject ?? new JObject();
            // Google không trả "enforce" (script của chủ dự án) → CHẶN (đúng ý «tự mở khoá / tự ngắt truy cập»); trả false → chỉ cảnh báo
            var en = G(r, "enforce"); if (en == "") en = G(kq.Data, "enforce");
            // Chủ dự án 06/12 tối: PENDING (máy chủ mới chờ kích hoạt) CHỈ CẢNH BÁO, không chặn — trừ khi Google trả rõ "enforce": true
            // Trạng thái lạ (vd script trả "ERROR" / "INVALID" khi tự lỗi) → không rõ, xử lý như mất kết nối (không vì lỗi script mà khoá cả công ty)
            kq.EnforceTuGoogle = en != "" ? (en.Equals("true", StringComparison.OrdinalIgnoreCase) || en == "1")
                : kq.TrangThai switch { "PENDING" => false, "EXPIRED" or "LOCKED" => true, "ACTIVE" => (bool?)null, _ => null };
            if (kq.TrangThai == "ACTIVE" && en == "") kq.EnforceTuGoogle = true;
            kq.MaxUsers = int.TryParse(G(kq.Data, "maxUsers", "MaxUsers", "soUser"), out var mu) && mu > 0 ? mu : null;
            kq.ExpireDate = Ngay(G(kq.Data, "expireDate", "ExpireDate", "ngayHetHan", "NgayHetHan", "expire"));
            if (kq.ExpireDate != null) kq.ConNgay = (int)Math.Floor((kq.ExpireDate.Value - DateTime.Now).TotalDays);
            DocKetNoi(kq);
        }

        private static readonly string[] _tenKetNoi = { "ketNoi", "connection", "connectionString", "dbConnection" };
        /// <summary>06/12/2026 — data.ketNoi = chuỗi «sb1:…» (cột KetNoi trên Sheet) → giải mã, kiểm; xoá khỏi Data để không lộ ra FE</summary>
        private static void DocKetNoi(BanQuyenDanhGia kq)
        {
            var kn = G(kq.Data, _tenKetNoi);
            foreach (var p in kq.Data.Properties().Where(p => _tenKetNoi.Any(t => t.Equals(p.Name, StringComparison.OrdinalIgnoreCase))).ToList()) p.Remove();
            kq.KetNoi = null; kq.LoiKetNoi = null; kq.KetNoiTen = null;
            if (kn == "") return;
            // TÊN chuỗi kết nối trong appsettings (vd DatabaseContext1) — DanhGia đọc + giải mã bằng cấu hình máy chủ
            if (System.Text.RegularExpressions.Regex.IsMatch(kn, @"^[A-Za-z][A-Za-z0-9_.\-]{0,63}$")) { kq.KetNoiTen = kn; return; }
            if (!EncryptDecrypt.LaChuoiMaHoaMoi(kn)) { kq.LoiKetNoi = "Ô KetNoi phải là tên chuỗi (vd DatabaseContext1) hoặc chuỗi «sb1:…» / «sb2:…» (không nhận chuỗi kết nối dạng thường để không lộ mật khẩu) — đang dùng chuỗi trong appsettings."; return; }
            try
            {
                var cs = new EncryptDecrypt().GiaiSb1(kn);
                if (!EncryptDecrypt.LaChuoiKetNoiThuong(cs)) throw new InvalidOperationException("giải ra không phải chuỗi kết nối");
                kq.KetNoi = cs;
            }
            catch (Exception e) { kq.LoiKetNoi = "Ô KetNoi không giải mã được (" + e.Message + ") — đang dùng chuỗi trong appsettings."; }
        }

        /// <summary>Ô KetNoi là tên (vd DatabaseContext1) → lấy ConnectionStrings:&lt;tên&gt; trong appsettings, giải mã (chuỗi thường / sb1 / dạng cũ)</summary>
        private void ChuoiTheoTen(BanQuyenDanhGia kq)
        {
            if (kq.KetNoiTen == null) return;
            if (kq.KetNoiTen.Equals("DatabaseContext", StringComparison.OrdinalIgnoreCase)) { kq.KetNoi = null; return; }   // = chuỗi mặc định
            var v = _config.GetConnectionString(kq.KetNoiTen);
            if (string.IsNullOrWhiteSpace(v)) { kq.LoiKetNoi = "appsettings.json không có ConnectionStrings:" + kq.KetNoiTen + " — đang dùng DatabaseContext."; return; }
            try
            {
                var cs = _enc.DecryptText(v);
                if (!EncryptDecrypt.LaChuoiKetNoiThuong(cs)) throw new InvalidOperationException("giải ra không phải chuỗi kết nối");
                kq.KetNoi = cs;
            }
            catch (Exception e) { kq.LoiKetNoi = "ConnectionStrings:" + kq.KetNoiTen + " không giải mã được (" + e.Message + ") — đang dùng DatabaseContext."; }
        }

        /// <summary>bound đang phục vụ cho chọn CSDL: CHỈ theo X-SB-Host của chính lệnh (localhost / không có header → null = CSDL mặc định appsettings).
        /// 06/12/2026: bỏ dự phòng «tên miền gần nhất» — lệnh không kèm header (job nền, công cụ ngoài) từng nối nhầm CSDL của tên miền vừa thấy;
        /// FE gắn X-SB-Host ở mọi lệnh gọi BE có dữ liệu (BaseControlller, Account đăng nhập, MenuTai — FE/Helpers/Common.GanTenMien).
        /// Kiểm bản quyền (DanhGia) vẫn dùng tên miền gần nhất như cũ.</summary>
        public static string? BoundDangPhucVu(string? hostHeader)
        {
            var h = (hostHeader ?? "").Trim();
            if (h == "") return null;
            h = h.StartsWith("[") ? h.Trim('[', ']') : h.Split(':')[0];
            if (h == "" || LaLocalhost(h)) return null;
            return BoundTuHost(h);
        }

        public BanQuyenDanhGia DanhGia(string? host, bool epHoiLai = false)
        {
            var s = CauHinh();
            host = (host ?? "").Trim();
            if (host != "" && !LaLocalhost(host.Split(':')[0])) _hostGanNhat = host;
            if (host == "") host = _hostGanNhat;
            var h = host.Split(':')[0];
            var kq = new BanQuyenDanhGia { Host = h, Bound = BoundTuHost(h) };
            kq.Enforce = s.EnforceLicense ?? (_enforceBiet.TryGetValue(kq.Bound, out var eb) && eb);
            // BE được gọi thẳng (không X-SB-Host) và chưa thấy tên miền nào từ FE (vừa khởi động) → không đoán bound (tránh đăng ký nhầm tên máy lên Sheet); FE middleware kiểm
            if (h == "") { kq.BoQua = true; kq.LyDoBoQua = "Chưa biết tên miền người dùng (FE kiểm)"; kq.TrangThai = "BO_QUA"; kq.LyDo = kq.LyDoBoQua; return kq; }

            // 1. Đang lập trình: bỏ qua hoàn toàn (không gọi Google)
            if (_env.IsDevelopment()) { kq.BoQua = true; kq.LyDoBoQua = "Môi trường Development"; }
            else if (s.BypassLicenseCheck) { kq.BoQua = true; kq.LyDoBoQua = "LicenseSettings:BypassLicenseCheck = true"; }
            else if (LaLocalhost(h)) { kq.BoQua = true; kq.LyDoBoQua = "Truy cập từ localhost"; }
            if (kq.BoQua) { kq.TrangThai = "BO_QUA"; kq.LyDo = kq.LyDoBoQua; return kq; }

            // 2. Bộ nhớ RAM: chỉ kết quả ĐƯỢC PHÉP, CacheMinutes phút theo bound
            var khoa = "sb-banquyen:" + kq.Bound;
            if (!epHoiLai && _ram.TryGetValue(khoa, out BanQuyenDanhGia? nho) && nho != null) { if (s.EnforceLicense.HasValue) nho.Enforce = s.EnforceLicense.Value; return nho; }
            // bị từ chối: không nhớ, chỉ chống dồn lệnh (nhiều trang / người cùng lúc) 5 giây; đang ở chế độ chỉ cảnh báo thì hỏi lại sau 5 phút (không chặn ai)
            if (!epHoiLai && _tuChoi.TryGetValue(kq.Bound, out var tc) && DateTime.UtcNow - tc.Luc < TimeSpan.FromSeconds(tc.Kq.Enforce ? 5 : 300)) return tc.Kq;

            if (string.IsNullOrWhiteSpace(s.ApiUrl))
            {
                kq.TrangThai = "CHUA_CAU_HINH"; kq.LyDo = "Bản phần mềm này chưa gắn địa chỉ máy chủ bản quyền.";
                kq.Enforce = s.EnforceLicense ?? false;
                if (!kq.Enforce) kq.CanhBao = "Bản quyền: " + kq.LyDo + " (đang ở chế độ chỉ cảnh báo).";
                return NhoTuChoi(kq);
            }
            // 3. Hỏi thẳng Google Apps Script
            try
            {
                using var rq = new HttpRequestMessage(HttpMethod.Post, s.ApiUrl.Trim())
                { Content = new StringContent(new JObject { ["bound"] = kq.Bound, ["machine"] = Environment.MachineName }.ToString(Newtonsoft.Json.Formatting.None), Encoding.UTF8, "application/json") };
                using var rs = _http.Send(rq);   // Web App trả 302 → script.googleusercontent.com; HttpClient tự theo
                var txt = rs.Content.ReadAsStringAsync().GetAwaiter().GetResult();
                if (!rs.IsSuccessStatusCode) throw new Exception($"Máy chủ bản quyền trả mã {(int)rs.StatusCode}.");
                JObject r;
                try { r = JObject.Parse(txt); } catch { throw new Exception("Máy chủ bản quyền trả về không phải JSON (kiểm tra URL Web App, quyền truy cập «Anyone»)."); }
                DocKetQua(kq, r);
                ChuoiTheoTen(kq);
                if (_enforceBiet.Count > 200) _enforceBiet.Clear();
                if (kq.EnforceTuGoogle.HasValue) _enforceBiet[kq.Bound] = kq.EnforceTuGoogle.Value;
                kq.Enforce = s.EnforceLicense ?? kq.EnforceTuGoogle ?? (_enforceBiet.TryGetValue(kq.Bound, out var eb2) && eb2);
            }
            catch (Exception ex)
            {
                kq.Allowed = false; kq.TrangThai = "MAT_KET_NOI"; kq.LyDo = "Không kết nối được máy chủ bản quyền: " + ex.Message;
            }
            if (kq.LyDo == "") kq.LyDo = kq.TrangThai switch
            {
                "ACTIVE" => "Bản quyền hợp lệ.",
                "PENDING" => "Hệ thống đang chờ kích hoạt bản quyền cho máy chủ: " + kq.Bound,
                "EXPIRED" => "Bản quyền đã hết hạn.",
                "LOCKED" => "Bản quyền đã bị khoá.",
                _ => "Bản quyền chưa được cho phép (" + kq.TrangThai + ")."
            };
            if (kq.Allowed)
            {
                // 06/12/2026 — CSDL theo dòng bản quyền: ô KetNoi hợp lệ → dùng; trống → về appsettings; hỏng → giữ nguyên chuỗi đang dùng + cảnh báo
                if (kq.LoiKetNoi == null) ENCRYPT.KetNoiDong.Dat(kq.Bound, kq.KetNoi);
                if (kq.ConNgay != null && kq.ConNgay <= 15) kq.CanhBao = $"Bản quyền còn {kq.ConNgay} ngày (hết hạn {kq.ExpireDate:dd/MM/yyyy}).";
                kq.NhoDen = DateTime.Now.AddMinutes(s.CacheMinutes);
                if (kq.LoiKetNoi != null) kq.CanhBao = (kq.CanhBao == "" ? "" : kq.CanhBao + " ") + "Bản quyền: " + kq.LoiKetNoi;
                _ram.Set(khoa, kq, TimeSpan.FromMinutes(s.CacheMinutes));
                _tuChoi.TryRemove(kq.Bound, out _);
                return kq;
            }
            if (!kq.Enforce) kq.CanhBao = "Bản quyền: " + kq.LyDo + " (đang ở chế độ chỉ cảnh báo).";
            return NhoTuChoi(kq);
        }

        private static BanQuyenDanhGia NhoTuChoi(BanQuyenDanhGia kq)
        {
            if (_tuChoi.Count > 200) _tuChoi.Clear();
            _tuChoi[kq.Bound] = (DateTime.UtcNow, kq);
            return kq;
        }

        private static string Ten(string tt) => tt switch
        {
            "ACTIVE" => "Hợp lệ", "PENDING" => "Chờ kích hoạt", "EXPIRED" => "Hết hạn", "LOCKED" => "Đã khoá", "BO_QUA" => "Bỏ qua kiểm tra",
            "CHUA_CAU_HINH" => "Chưa cấu hình", "MAT_KET_NOI" => "Mất kết nối máy chủ bản quyền", _ => tt
        };

        public object TrangThai(string? host, bool epHoiLai = false)
        {
            var kq = DanhGia(host, epHoiLai);
            var s = CauHinh();
            return new
            {
                kq.Allowed, kq.TrangThai, TenTrangThai = Ten(kq.TrangThai), kq.LyDo, kq.HopLe, kq.BoQua, kq.LyDoBoQua, kq.Enforce, kq.ChoPhep, kq.CanhBao,
                kq.Bound, kq.Host, MayChu = Environment.MachineName, kq.MaxUsers, kq.ExpireDate, kq.ConNgay, kq.LucKiem, kq.NhoDen,
                CustomerName = G(kq.Data, "customer", "customerName", "tenDonVi", "donVi"), PlanName = G(kq.Data, "plan", "planName", "goi"),
                Data = kq.Data, CsdlRieng = ENCRYPT.KetNoiDong.TenCsdl(kq.Bound), kq.KetNoiTen, kq.LoiKetNoi, SoTaiKhoan = DemTaiKhoan(), CoApiUrl = !string.IsNullOrWhiteSpace(s.ApiUrl), s.CacheMinutes
            };
        }

        private int? DemTaiKhoan()
        {
            try
            {
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand("SELECT COUNT(1) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 0) = 1", cn);
                return Convert.ToInt32(cmd.ExecuteScalar());
            }
            catch { return null; }
        }

        /// <summary>data.maxUsers đang áp dụng (null = không giới hạn / bỏ qua / chưa được phép)</summary>
        public int? GioiHanTaiKhoan(string? host)
        {
            var kq = DanhGia(host);
            return !kq.BoQua && kq.Allowed ? kq.MaxUsers : null;
        }
    }
}
