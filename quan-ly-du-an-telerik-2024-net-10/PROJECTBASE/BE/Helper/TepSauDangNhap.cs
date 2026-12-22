using System.Collections.Concurrent;
using System.Text;
using System.Text.Json;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.JwtBearer;

namespace BE.Helper
{
    /// <summary>
    /// 12/12/2026 — ĐƯA wwwroot/Files RA SAU ĐĂNG NHẬP (DOCUMENTS/RaSoat_TongThe_12-12.md mục 3 / 1.4, chủ dự án chọn «cách A — qua FE»).
    /// Trình duyệt lấy tệp qua FE (/Files/… trên FE, chuyển tiếp sang đây kèm mã đăng nhập người dùng — FE HomeController.TepBE.cs);
    /// BE chỉ cần kiểm yêu cầu /Files/… có mã đăng nhập (Authorization: Bearer) hợp lệ hay không.
    /// appsettings BE «TepSauDangNhap»:
    ///   "CheDo": "Tat" (như cũ) | "GhiNhatKy" (MẶC ĐỊNH — không chặn, chỉ ghi lại lần tải thiếu mã đăng nhập để tìm màn còn sót) | "Chan" (trả 401)
    ///   "CongKhai": [ "Files/no-image.png", … ] — tiền tố đường dẫn luôn cho tải (ảnh mặc định…)
    /// Nhật ký: &lt;thư mục BE&gt;/Logs/TepKhongDangNhap/yyyy-MM-dd.json (gộp theo đường dẫn + trang gọi, có số lần) — NGOÀI wwwroot.
    /// Đổi CheDo chỉ cần sửa appsettings.json (đọc lại khi tệp đổi), không cần build lại.
    /// </summary>
    public static class TepSauDangNhap
    {
        public const string TAT = "Tat", GHI = "GhiNhatKy", CHAN = "Chan";
        static readonly string[] CONG_KHAI_MAC_DINH = { "Files/no-image.png", "Files/no-avatar.png", "Files/logo" };

        sealed class Muc { public string DuongDan = ""; public string Trang = ""; public string Loai = ""; public long Dem; public string LanDau = ""; public string LanCuoi = ""; public string IpMau = ""; public string TrinhDuyet = ""; }
        static readonly ConcurrentDictionary<string, Muc> _ngay = new();
        static string _ngayHienTai = "";
        static readonly object _khoaGhi = new();
        static DateTime _lanGhi = DateTime.MinValue;
        const int TOI_DA_MUC = 20000;

        public static string CheDo(IConfiguration cfg)
        {
            var v = (cfg["TepSauDangNhap:CheDo"] ?? GHI).Trim();
            if (v.Equals(TAT, StringComparison.OrdinalIgnoreCase)) return TAT;
            if (v.Equals(CHAN, StringComparison.OrdinalIgnoreCase)) return CHAN;
            return GHI;
        }

        static bool LaCongKhai(IConfiguration cfg, string duong)
        {
            var ds = cfg.GetSection("TepSauDangNhap:CongKhai").Get<string[]>();
            foreach (var t in (ds is { Length: > 0 } ? ds : CONG_KHAI_MAC_DINH))
            {
                var x = "/" + (t ?? "").Trim().TrimStart('~').TrimStart('/');
                if (x.Length > 1 && duong.StartsWith(x, StringComparison.OrdinalIgnoreCase)) return true;
            }
            return false;
        }

        public static string ThuMucNhatKy(IWebHostEnvironment env) => Path.Combine(env.ContentRootPath, "Logs", "TepKhongDangNhap");

        /// <summary>Đặt TRƯỚC UseStaticFiles (sau bước đổi dạng Unicode tên tệp).</summary>
        public static void Dung(WebApplication app)
        {
            app.Use(async (ctx, next) =>
            {
                var p = ctx.Request.Path.Value;
                if (string.IsNullOrEmpty(p) || !p.StartsWith("/Files/", StringComparison.OrdinalIgnoreCase)
                    || !(HttpMethods.IsGet(ctx.Request.Method) || HttpMethods.IsHead(ctx.Request.Method)))
                { await next(); return; }
                var cfg = app.Configuration;
                var che = CheDo(cfg);
                if (che == TAT || LaCongKhai(cfg, p)) { await next(); return; }

                bool coMa = false;
                if (ctx.Request.Headers.Authorization.ToString().StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase))
                {
                    try { var kq = await ctx.AuthenticateAsync(JwtBearerDefaults.AuthenticationScheme); coMa = kq.Succeeded; } catch { coMa = false; }
                }
                if (coMa) { await next(); return; }

                // chỉ ghi khi tệp có thật (đường dẫn rác / dò quét không làm đầy nhật ký)
                if (app.Environment.WebRootFileProvider.GetFileInfo(p).Exists || app.Environment.WebRootFileProvider.GetFileInfo(p + MODELS.COMMON.KhoTepDoc.DUOI_DAU).Exists) Ghi(app.Environment, ctx, p);
                if (che == CHAN)
                {
                    ctx.Response.StatusCode = StatusCodes.Status401Unauthorized;
                    ctx.Response.Headers["Cache-Control"] = "no-store";
                    ctx.Response.ContentType = "text/plain; charset=utf-8";
                    await ctx.Response.WriteAsync("Cần đăng nhập để xem tệp.");
                    return;
                }
                await next();
            });
        }

        static void Ghi(IWebHostEnvironment env, HttpContext ctx, string duong)
        {
            try
            {
                var nay = DateTime.Now;
                var ngay = nay.ToString("yyyy-MM-dd");
                lock (_khoaGhi)
                {
                    if (_ngayHienTai != ngay) { if (_ngayHienTai != "") XaGhi(env, _ngayHienTai); _ngay.Clear(); _ngayHienTai = ngay; }
                }
                var trang = ctx.Request.Headers.Referer.ToString();
                if (Uri.TryCreate(trang, UriKind.Absolute, out var u)) trang = u.GetLeftPart(UriPartial.Path); else trang = trang.Length > 0 ? "(khác)" : "(không có — mở thẳng / máy chủ gọi)";
                var thuMuc = duong.Split('/', StringSplitOptions.RemoveEmptyEntries);
                var loai = thuMuc.Length > 2 ? thuMuc[0] + "/" + thuMuc[1] : (thuMuc.Length > 1 ? thuMuc[0] : duong);
                var khoa = duong + "\n" + trang;
                if (!_ngay.ContainsKey(khoa) && _ngay.Count >= TOI_DA_MUC) return;
                var gio = nay.ToString("HH:mm:ss");
                var m = _ngay.GetOrAdd(khoa, _ => new Muc { DuongDan = duong, Trang = trang, Loai = loai, LanDau = gio, IpMau = ctx.Connection.RemoteIpAddress?.ToString() ?? "", TrinhDuyet = Cat(ctx.Request.Headers.UserAgent.ToString(), 160) });
                Interlocked.Increment(ref m.Dem); m.LanCuoi = gio;
                if ((nay - _lanGhi).TotalSeconds >= 60) { _lanGhi = nay; XaGhi(env, ngay); }
            }
            catch { /* nhật ký không được làm hỏng việc tải tệp */ }
        }

        static string Cat(string s, int n) => s.Length > n ? s.Substring(0, n) : s;

        /// <summary>Ghi bảng gộp ra đĩa (gọi tối đa mỗi phút + khi qua ngày + khi tắt máy chủ).</summary>
        public static void XaGhi(IWebHostEnvironment env, string? ngay = null)
        {
            try
            {
                ngay ??= _ngayHienTai; if (string.IsNullOrEmpty(ngay)) return;
                if (ngay != _ngayHienTai) return;
                var ds = _ngay.Values.OrderByDescending(x => x.Dem).Select(x => new { x.DuongDan, x.Loai, x.Trang, x.Dem, x.LanDau, x.LanCuoi, x.IpMau, x.TrinhDuyet }).ToList();
                if (ds.Count == 0) return;
                var thu = ThuMucNhatKy(env); Directory.CreateDirectory(thu);
                var tep = Path.Combine(thu, ngay + ".json");
                lock (_khoaGhi) File.WriteAllText(tep, JsonSerializer.Serialize(new { ngay, soMuc = ds.Count, tongLan = ds.Sum(x => x.Dem), ghiLuc = DateTime.Now.ToString("s"), muc = ds }, new JsonSerializerOptions { WriteIndented = true, Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping }), Encoding.UTF8);
            }
            catch { }
        }

        /// <summary>Đọc nhật ký một ngày (cho màn quản trị): gộp theo thư mục + trang gọi.</summary>
        public static object Doc(IWebHostEnvironment env, IConfiguration cfg, string? ngay)
        {
            ngay = string.IsNullOrWhiteSpace(ngay) ? DateTime.Now.ToString("yyyy-MM-dd") : ngay.Trim();
            if (!DateTime.TryParseExact(ngay, "yyyy-MM-dd", null, System.Globalization.DateTimeStyles.None, out _)) return new { loi = "Ngày không hợp lệ (yyyy-MM-dd)." };
            if (ngay == _ngayHienTai) XaGhi(env, ngay);
            var thu = ThuMucNhatKy(env);
            var cacNgay = Directory.Exists(thu) ? Directory.GetFiles(thu, "*.json").Select(Path.GetFileNameWithoutExtension).OrderByDescending(x => x).Take(60).ToList() : new List<string?>();
            var tep = Path.Combine(thu, ngay + ".json");
            JsonElement? noiDung = null;
            if (File.Exists(tep)) { try { using var d = JsonDocument.Parse(File.ReadAllText(tep)); noiDung = d.RootElement.Clone(); } catch { } }
            return new { ngay, cheDo = CheDo(cfg), cacNgay, noiDung };
        }
    }
}
