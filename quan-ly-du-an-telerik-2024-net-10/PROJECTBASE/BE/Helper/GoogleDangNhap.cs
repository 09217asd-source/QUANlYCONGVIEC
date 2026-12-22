using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Caching.Memory;
using Newtonsoft.Json.Linq;
using System.Data;
using System.Security.Cryptography;
using System.Text;

namespace BE.Helper
{
    /// <summary>
    /// 12/12/2026 — «Đăng nhập với Google» theo dạng CỔNG ĐĂNG NHẬP (sau này cho thuê nhiều tên miền dùng một cổng chung, khách không giữ Secret):
    ///   1. FE chuyển người dùng tới Google (authorization code + PKCE + state + nonce), Google trả mã về /Account/GoogleCallback của FE.
    ///   2. FE gửi mã cho BE «google-xacthuc»: BE (giữ Client Secret) đổi mã lấy id_token TRỰC TIẾP từ oauth2.googleapis.com qua TLS
    ///      (OIDC cho phép không kiểm chữ ký khi nhận thẳng từ token endpoint), kiểm aud / iss / exp / nonce / email_verified / hd,
    ///      rồi ký «phiếu đăng nhập» (HMAC, sống 120 giây, dùng một lần, gắn tên miền X-SB-Host).
    ///   3. FE dùng phiếu cho «google-dangnhap» hoặc «google-lienket». Bước 2 sau này chạy ở cổng chung; bước 3 vẫn ở BE của khách.
    /// Cấu hình: HT_DANGNHAP_GOOGLE_CAUHINH (Cấu hình chung › Đăng nhập Google, chỉ admin/ceo; Secret mã hoá sb1:).
    /// Biến môi trường / appsettings máy chủ «Google:ClientId», «Google:ClientSecret», «Google:Hd» nếu đặt thì ƯU TIÊN.
    /// </summary>
    public static class GoogleDangNhap
    {
        public sealed class CauHinh
        {
            public bool Bat { get; set; }
            public string? ClientId { get; set; }
            public string? Secret { get; set; }
            public string? Hd { get; set; }
            public bool ChanPhienKhoa { get; set; } = true;
            public DateTime? NgaySua { get; set; }
            public string? NguoiSua { get; set; }
            public int SoLienKet { get; set; }
            public bool TuMayChu { get; set; }
            public bool CoTheDung => Bat && !string.IsNullOrWhiteSpace(ClientId) && !string.IsNullOrWhiteSpace(Secret);
        }

        public sealed record DanhTinh(string Sub, string Email, string? Ten, string? Hd);

        private static readonly HttpClient _http = new() { Timeout = TimeSpan.FromSeconds(15) };
        private const string TOKEN_URL = "https://oauth2.googleapis.com/token";

        private static string ChuoiKetNoi(HttpContext http)
        {
            var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            return enc.DecryptText(cfg.GetConnectionString("DatabaseContext"));
        }

        public static SqlConnection MoKetNoi(HttpContext http)
        {
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(ChuoiKetNoi(http));
            cn.Open();
            return cn;
        }

        /// <summary>Chạy thủ tục, trả các dòng dạng JObject (tên cột giữ nguyên).</summary>
        public static List<JObject> ChaySp(HttpContext http, string sp, params (string Ten, object? GiaTri)[] ts)
        {
            using var cn = MoKetNoi(http);
            using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
            foreach (var (ten, gt) in ts) cmd.Parameters.AddWithValue(ten, gt ?? DBNull.Value);
            using var rd = cmd.ExecuteReader();
            var ds = new List<JObject>();
            while (rd.Read())
            {
                var o = new JObject();
                for (int i = 0; i < rd.FieldCount; i++) o[rd.GetName(i)] = rd.IsDBNull(i) ? JValue.CreateNull() : JToken.FromObject(rd.GetValue(i));
                ds.Add(o);
            }
            return ds;
        }

        /// <summary>JObject → Dictionary để trả qua API (BE tuần tự bằng System.Text.Json, không hiểu JObject).</summary>
        public static Dictionary<string, object?> Thuong(JObject o) => o.Properties().ToDictionary(x => x.Name, x => x.Value.Type == JTokenType.Null ? null : ((JValue)x.Value).Value);

        public static void XoaNhoCauHinh(HttpContext http)
        {
            try { http.RequestServices.GetRequiredService<IMemoryCache>().Remove("googlecauhinh:" + ChuoiKetNoi(http).GetHashCode()); } catch { }
        }

        /// <summary>Cấu hình hiện hành (nhớ 60 giây). Thiếu bảng / lỗi → coi như tắt.</summary>
        public static CauHinh DocCauHinh(HttpContext http)
        {
            var cfgApp = http.RequestServices.GetRequiredService<IConfiguration>();
            CauHinh ch;
            try
            {
                var cache = http.RequestServices.GetRequiredService<IMemoryCache>();
                var khoa = "googlecauhinh:" + ChuoiKetNoi(http).GetHashCode();
                if (!cache.TryGetValue(khoa, out CauHinh? nho) || nho == null)
                {
                    var r = ChaySp(http, "dbo.sp_HT_DangNhapGoogle_CauHinh_Doc").FirstOrDefault();
                    nho = new CauHinh();
                    if (r != null)
                    {
                        nho.Bat = r.Value<bool?>("Bat") ?? false;
                        nho.ClientId = r.Value<string>("ClientId");
                        var ma = r.Value<string>("SecretMaHoa");
                        if (!string.IsNullOrWhiteSpace(ma)) { try { nho.Secret = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>().DecryptText(ma); } catch { nho.Secret = null; } }
                        nho.Hd = r.Value<string>("Hd");
                        nho.ChanPhienKhoa = r.Value<bool?>("ChanPhienKhoa") ?? true;
                        nho.NgaySua = r.Value<DateTime?>("NgaySua");
                        nho.NguoiSua = r.Value<string>("NguoiSua");
                        nho.SoLienKet = r.Value<int?>("SoLienKet") ?? 0;
                    }
                    cache.Set(khoa, nho, TimeSpan.FromSeconds(60));
                }
                ch = new CauHinh { Bat = nho.Bat, ClientId = nho.ClientId, Secret = nho.Secret, Hd = nho.Hd, ChanPhienKhoa = nho.ChanPhienKhoa, NgaySua = nho.NgaySua, NguoiSua = nho.NguoiSua, SoLienKet = nho.SoLienKet };
            }
            catch { ch = new CauHinh(); }
            // máy chủ đặt sẵn (biến môi trường Google__ClientId / Google__ClientSecret / Google__Hd) → ưu tiên
            var idMay = cfgApp["Google:ClientId"]; var secMay = cfgApp["Google:ClientSecret"]; var hdMay = cfgApp["Google:Hd"];
            if (!string.IsNullOrWhiteSpace(idMay) && !string.IsNullOrWhiteSpace(secMay)) { ch.ClientId = idMay.Trim(); ch.Secret = secMay.Trim(); ch.TuMayChu = true; }
            if (!string.IsNullOrWhiteSpace(hdMay)) ch.Hd = hdMay.Trim();
            return ch;
        }

        /// <summary>Redirect URI hợp lệ: https (hoặc http localhost) và đúng đường /Account/GoogleCallback.</summary>
        public static bool RedirectHopLe(string? uri)
        {
            if (!Uri.TryCreate(uri, UriKind.Absolute, out var u)) return false;
            if (!u.AbsolutePath.Equals("/Account/GoogleCallback", StringComparison.OrdinalIgnoreCase)) return false;
            return u.Scheme == Uri.UriSchemeHttps || (u.Scheme == Uri.UriSchemeHttp && (u.IsLoopback || u.Host.EndsWith(".localhost", StringComparison.OrdinalIgnoreCase)));
        }

        /// <summary>Đổi mã Google lấy danh tính đã kiểm. Lỗi → Exception với lời báo dễ hiểu.</summary>
        public static async Task<DanhTinh> DoiMaAsync(CauHinh ch, string code, string redirectUri, string verifier, string nonce)
        {
            if (!ch.CoTheDung) throw new Exception("Đăng nhập Google chưa được bật trên hệ thống.");
            var noiDung = new FormUrlEncodedContent(new Dictionary<string, string>
            {
                ["code"] = code, ["client_id"] = ch.ClientId!, ["client_secret"] = ch.Secret!, ["redirect_uri"] = redirectUri,
                ["grant_type"] = "authorization_code", ["code_verifier"] = verifier
            });
            using var r = await _http.PostAsync(TOKEN_URL, noiDung);
            var json = JObject.Parse(await r.Content.ReadAsStringAsync());
            if (!r.IsSuccessStatusCode)
            {
                var loi = json.Value<string>("error");
                throw new Exception(loi == "invalid_client" ? "Cấu hình Google (Client ID / Secret) không đúng. Vui lòng báo quản trị viên."
                    : loi == "redirect_uri_mismatch" ? "Địa chỉ trả về chưa khai trên Google Cloud Console. Vui lòng báo quản trị viên."
                    : "Google từ chối đăng nhập (mã đã hết hạn hoặc đã dùng). Vui lòng thử lại.");
            }
            var idToken = json.Value<string>("id_token") ?? throw new Exception("Google không trả danh tính.");
            var phan = idToken.Split('.');
            if (phan.Length < 2) throw new Exception("Danh tính Google không hợp lệ.");
            var p = JObject.Parse(Encoding.UTF8.GetString(Base64UrlGiai(phan[1])));
            var aud = p["aud"];
            bool dungAud = aud is JArray arr ? arr.Any(x => x.ToString() == ch.ClientId) : aud?.ToString() == ch.ClientId;
            var iss = p.Value<string>("iss");
            var exp = p.Value<long?>("exp") ?? 0;
            if (!dungAud || (iss != "https://accounts.google.com" && iss != "accounts.google.com") || DateTimeOffset.UtcNow.ToUnixTimeSeconds() > exp + 60)
                throw new Exception("Danh tính Google không hợp lệ.");
            if (!string.Equals(p.Value<string>("nonce"), nonce, StringComparison.Ordinal)) throw new Exception("Phiên đăng nhập Google không khớp. Vui lòng thử lại.");
            var emailOk = p["email_verified"]?.ToString().Equals("true", StringComparison.OrdinalIgnoreCase) == true;
            var sub = p.Value<string>("sub"); var email = p.Value<string>("email");
            if (string.IsNullOrWhiteSpace(sub) || string.IsNullOrWhiteSpace(email) || !emailOk) throw new Exception("Email của tài khoản Google chưa được xác minh.");
            var hd = p.Value<string>("hd");
            if (!string.IsNullOrWhiteSpace(ch.Hd) && !string.Equals(hd, ch.Hd, StringComparison.OrdinalIgnoreCase))
                throw new Exception("Chỉ chấp nhận tài khoản Google của tên miền " + ch.Hd + ".");
            return new DanhTinh(sub!, email!.Trim().ToLowerInvariant(), p.Value<string>("name"), hd);
        }

        /// <summary>«Kiểm tra» ở thẻ cấu hình: gọi Google bằng mã giả — invalid_client = sai Client ID / Secret; invalid_grant = Client ID + Secret đúng.</summary>
        public static async Task<(bool Dung, string ThongBao)> KiemTraAsync(string clientId, string secret)
        {
            try
            {
                using var r = await _http.PostAsync(TOKEN_URL, new FormUrlEncodedContent(new Dictionary<string, string>
                {
                    ["code"] = "sb-kiemtra", ["client_id"] = clientId, ["client_secret"] = secret,
                    ["redirect_uri"] = "https://localhost/Account/GoogleCallback", ["grant_type"] = "authorization_code"
                }));
                var loi = JObject.Parse(await r.Content.ReadAsStringAsync()).Value<string>("error");
                return loi switch
                {
                    "invalid_grant" or "redirect_uri_mismatch" => (true, "Client ID và Client Secret đúng. Nhớ khai địa chỉ trả về trên Google Cloud Console."),
                    "invalid_client" or "unauthorized_client" => (false, "Sai Client ID hoặc Client Secret (hoặc Secret đã bị xoá trên Google)."),
                    _ => (false, "Google trả: " + (loi ?? ((int)r.StatusCode).ToString()))
                };
            }
            catch (Exception ex) { return (false, "Không gọi được Google từ máy chủ: " + ex.Message); }
        }

        // ---------------- phiếu đăng nhập (HMAC, 120 giây, một lần, gắn tên miền) ----------------
        private static byte[] KhoaPhieu(IConfiguration cfg) => SHA256.HashData(Encoding.UTF8.GetBytes((cfg["Jwt:Key"] ?? "") + "|sb-google-phieu"));
        private static string Base64Url(byte[] b) => Convert.ToBase64String(b).TrimEnd('=').Replace('+', '-').Replace('/', '_');
        private static byte[] Base64UrlGiai(string s)
        {
            s = s.Replace('-', '+').Replace('_', '/');
            return Convert.FromBase64String(s.PadRight(s.Length + (4 - s.Length % 4) % 4, '='));
        }
        private static string TenMien(HttpContext http) => (http.Request.Headers["X-SB-Host"].FirstOrDefault() ?? http.Request.Host.Host ?? "").Trim().ToLowerInvariant();

        public static string KyPhieu(HttpContext http, DanhTinh dt)
        {
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            var noi = new JObject { ["sub"] = dt.Sub, ["email"] = dt.Email, ["host"] = TenMien(http), ["exp"] = DateTimeOffset.UtcNow.AddSeconds(120).ToUnixTimeSeconds(), ["n"] = Guid.NewGuid().ToString("N") };
            var than = Base64Url(Encoding.UTF8.GetBytes(noi.ToString(Newtonsoft.Json.Formatting.None)));
            using var h = new HMACSHA256(KhoaPhieu(cfg));
            return than + "." + Base64Url(h.ComputeHash(Encoding.UTF8.GetBytes(than)));
        }

        public static DanhTinh KiemPhieu(HttpContext http, string? phieu)
        {
            const string LOI = "Phiếu đăng nhập Google không hợp lệ hoặc đã hết hạn. Vui lòng thử lại.";
            if (string.IsNullOrWhiteSpace(phieu) || phieu.Count(c => c == '.') != 1) throw new Exception(LOI);
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            var hai = phieu.Split('.');
            using var h = new HMACSHA256(KhoaPhieu(cfg));
            var dung = h.ComputeHash(Encoding.UTF8.GetBytes(hai[0]));
            byte[] chuKy; try { chuKy = Base64UrlGiai(hai[1]); } catch { throw new Exception(LOI); }
            if (!CryptographicOperations.FixedTimeEquals(dung, chuKy)) throw new Exception(LOI);
            var o = JObject.Parse(Encoding.UTF8.GetString(Base64UrlGiai(hai[0])));
            if ((o.Value<long?>("exp") ?? 0) < DateTimeOffset.UtcNow.ToUnixTimeSeconds()) throw new Exception(LOI);
            if (!string.Equals(o.Value<string>("host"), TenMien(http), StringComparison.OrdinalIgnoreCase)) throw new Exception(LOI);
            var cache = http.RequestServices.GetRequiredService<IMemoryCache>();
            var khoa = "googlephieu:" + o.Value<string>("n");
            if (cache.TryGetValue(khoa, out _)) throw new Exception(LOI);   // đã dùng
            cache.Set(khoa, true, TimeSpan.FromMinutes(5));
            return new DanhTinh(o.Value<string>("sub")!, o.Value<string>("email")!, null, null);
        }
    }
}
