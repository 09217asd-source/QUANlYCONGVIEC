using System.Collections.Concurrent;
using System.IO.Compression;

namespace FE.Helpers
{
    /// <summary>
    /// 17/12/2026 — Ô bản đồ nền OpenStreetMap qua máy chủ, chuẩn chủ quyền Việt Nam (DOCUMENTS/ClaudeMemory/bando-osm-chuquyen-1712.md).
    ///   GET /api/map/tiles/{z}/{x}/{y}.png  (mọi bản đồ Kendo của SBBanDo — wwwroot/js/site.js — trỏ về đây, không gọi thẳng ra internet)
    ///   1. Ô nằm TRỌN trong vùng biển ngoài khơi Biển Đông (đa giác VUNG_NHAY_CAM, không chạm đất liền / đảo ven bờ Việt Nam), zoom 4–12
    ///      → trả ô màu nước biển chuẩn OSM #AAD3DF (wwwroot/images/osm-sea-tile.png, tự sinh khi khởi động nếu chưa có).
    ///   2. Ô khác: bộ nhớ đĩa (mặc định wwwroot/cache/tiles/{z}/{x}/{y}.png, cấu hình BanDo:ThuMucCache), còn hạn 30 ngày thì trả luôn;
    ///      chưa có / hết hạn → tải tile.openstreetmap.org bằng HttpClient «osm» (User-Agent theo chính sách OSM, tối đa 2 kết nối cùng lúc,
    ///      một ô chỉ tải một lần dù nhiều người cùng mở), ghi đĩa rồi trả.
    ///   3. OSM lỗi / quá thời gian: thử lại một lần → bản cũ trên đĩa (dù hết hạn) → ô biển không lưu đệm (lần sau tải lại).
    ///   Chống dùng làm proxy mở: chỉ phục vụ yêu cầu từ chính trang của hệ thống (Sec-Fetch-Site / Referer cùng tên miền).
    ///   Không thêm controller FE mới (quy ước dự án) — điểm cuối gắn đầu chuỗi xử lý như HeThongDiemCuoi, không qua đăng nhập / bản quyền
    ///   (trang quét QR công khai cũng có bản đồ).
    ///   Nhãn «Quần đảo Hoàng Sa / Trường Sa (Việt Nam)» + lớp che đảo ở mức zoom sâu: wwwroot/data/vn-sovereignty.geojson, vẽ bởi SBBanDo.
    /// </summary>
    public static class BanDoTile
    {
        public const string TEN_HTTP = "osm";
        private const string MAU_OSM = "https://tile.openstreetmap.org/{0}/{1}/{2}.png";
        private static readonly TimeSpan HAN_CACHE = TimeSpan.FromDays(30);
        private const int Z_NHAY_CAM_TU = 4, Z_NHAY_CAM_DEN = 12, Z_TOI_DA = 19;

        /// <summary>Vùng biển ngoài khơi Biển Đông bao quần đảo Hoàng Sa + Trường Sa (kinh độ, vĩ độ). Mép tây nằm ngoài lãnh hải 12 hải lý
        /// của Việt Nam (bờ / đảo ven bờ xa nhất: Mũi Đôi 109,46°; Lý Sơn 109,12°; Phú Quý 108,94°) ≥ 0,35° — để che cả đường ranh đứt đoạn
        /// OSM vẽ giữa bờ miền Trung và Hoàng Sa (~109,8–111,6°Đ); góc tây bắc ở phía đông điểm cuối đường phân định vịnh Bắc Bộ (17°47′B 108°41′Đ),
        /// dưới bờ nam Hải Nam (≥ 18,15°B); không chạm Palawan, Borneo.
        /// Ô phải nằm trọn trong vùng (không giao đất liền) mới thay bằng ô biển.</summary>
        private static readonly (double Lon, double Lat)[] VUNG_NHAY_CAM =
        {
            (109.0, 18.0), (113.8, 18.0), (115.5, 15.0), (117.0, 12.5), (116.7, 9.0), (115.8, 7.6),
            (113.5, 6.3), (111.5, 6.3), (110.0, 8.0), (109.5, 9.5), (109.5, 11.0), (109.85, 12.6),
            (109.6, 14.5), (109.5, 15.6), (109.5, 17.0)
        };

        private static string _thuMuc = "";
        private static string _tepBien = "";
        private static byte[] _oBien = Array.Empty<byte>();
        private static readonly SemaphoreSlim _gioiHan = new(2, 2);
        private static readonly ConcurrentDictionary<string, Lazy<Task<byte[]?>>> _dangTai = new();

        /// <summary>Program.cs trước builder.Build(): HttpClient «osm» kèm User-Agent hợp lệ (cấu hình BanDo:UserAgent).</summary>
        public static void CauHinh(WebApplicationBuilder builder)
        {
            var ua = builder.Configuration["BanDo:UserAgent"];
            if (string.IsNullOrWhiteSpace(ua)) ua = "SmartBee-QuanLyDuAn/1.0 (tile cache; ASP.NET Core)";
            builder.Services.AddHttpClient(TEN_HTTP, c =>
            {
                c.Timeout = TimeSpan.FromSeconds(10);
                c.DefaultRequestHeaders.UserAgent.ParseAdd(ua);
                c.DefaultRequestHeaders.Accept.ParseAdd("image/png");
            });
        }

        /// <summary>Program.cs ngay sau HeThongDiemCuoi.DungDau(app).</summary>
        public static void DungDau(WebApplication app)
        {
            var web = app.Environment.WebRootPath ?? Path.Combine(app.Environment.ContentRootPath, "wwwroot");
            var cauHinh = app.Configuration["BanDo:ThuMucCache"];
            _thuMuc = string.IsNullOrWhiteSpace(cauHinh) ? Path.Combine(web, "cache", "tiles")
                : Path.IsPathRooted(cauHinh) ? cauHinh : Path.Combine(app.Environment.ContentRootPath, cauHinh);
            _tepBien = Path.Combine(web, "images", "osm-sea-tile.png");
            _oBien = DocHoacSinhOBien(_tepBien);
            var hf = app.Services.GetRequiredService<IHttpClientFactory>();
            var log = app.Services.GetRequiredService<ILoggerFactory>().CreateLogger("BanDoTile");

            app.Use(async (ctx, next) =>
            {
                var p = ctx.Request.Path.Value ?? "";
                if (!p.StartsWith("/api/map/tiles/", StringComparison.OrdinalIgnoreCase) || !HttpMethods.IsGet(ctx.Request.Method)) { await next(); return; }
                if (!DocToaDo(p, out var z, out var x, out var y)) { ctx.Response.StatusCode = 404; return; }
                if (!CungTrang(ctx.Request)) { ctx.Response.StatusCode = 403; return; }
                ctx.Response.ContentType = "image/png";

                if (VungNhayCam(z, x, y))
                {
                    ctx.Response.Headers.CacheControl = "public, max-age=2592000";
                    ctx.Response.Headers["X-SB-Tile"] = "bien";
                    await ctx.Response.Body.WriteAsync(_oBien, ctx.RequestAborted);
                    return;
                }

                var tep = Path.Combine(_thuMuc, z.ToString(), x.ToString(), y + ".png");
                var fi = new FileInfo(tep);
                byte[]? du = null; string nguon = "cache";
                if (fi.Exists && fi.Length > 0 && DateTime.UtcNow - fi.LastWriteTimeUtc < HAN_CACHE)
                {
                    try { du = await File.ReadAllBytesAsync(tep, ctx.RequestAborted); } catch (IOException) { du = null; }
                }
                if (du == null)
                {
                    var khoa = z + "/" + x + "/" + y;
                    var lz = _dangTai.GetOrAdd(khoa, _ => new Lazy<Task<byte[]?>>(() => TaiVaLuu(hf, log, z, x, y, tep)));
                    try { du = await lz.Value; } finally { _dangTai.TryRemove(khoa, out _); }
                    nguon = "osm";
                    if (du == null && fi.Exists && fi.Length > 0)
                    {
                        try { du = await File.ReadAllBytesAsync(tep, ctx.RequestAborted); nguon = "cache-cu"; } catch (IOException) { du = null; }
                    }
                }
                if (du == null)
                {
                    ctx.Response.Headers.CacheControl = "no-store";
                    ctx.Response.Headers["X-SB-Tile"] = "du-phong";
                    await ctx.Response.Body.WriteAsync(_oBien, ctx.RequestAborted);
                    return;
                }
                ctx.Response.Headers.CacheControl = "public, max-age=2592000";
                ctx.Response.Headers["X-SB-Tile"] = nguon;
                await ctx.Response.Body.WriteAsync(du, ctx.RequestAborted);
            });
        }

        /// <summary>«/api/map/tiles/{z}/{x}/{y}.png» → z ∈ [0, 19], x, y ∈ [0, 2^z).</summary>
        private static bool DocToaDo(string p, out int z, out int x, out int y)
        {
            z = x = y = 0;
            var phan = p.Substring("/api/map/tiles/".Length).Split('/');
            if (phan.Length != 3 || !phan[2].EndsWith(".png", StringComparison.OrdinalIgnoreCase)) return false;
            if (!int.TryParse(phan[0], out z) || !int.TryParse(phan[1], out x) || !int.TryParse(phan[2][..^4], out y)) return false;
            if (z < 0 || z > Z_TOI_DA) return false;
            var n = 1 << z;
            return x >= 0 && x < n && y >= 0 && y < n;
        }

        /// <summary>Ảnh do chính trang hệ thống yêu cầu: Sec-Fetch-Site same-origin / none, hoặc Referer cùng tên miền.
        /// Trình duyệt cũ không gửi cả hai → cho qua (đã có bộ nhớ đĩa + giới hạn 2 kết nối tới OSM).</summary>
        private static bool CungTrang(HttpRequest rq)
        {
            var sfs = rq.Headers["Sec-Fetch-Site"].ToString();
            if (sfs.Length > 0) return sfs is "same-origin" or "none";
            var rf = rq.Headers.Referer.ToString();
            if (rf.Length == 0) return true;
            return Uri.TryCreate(rf, UriKind.Absolute, out var u) && string.Equals(u.Host, rq.Host.Host, StringComparison.OrdinalIgnoreCase);
        }

        /// <summary>Khung địa lý của ô (z, x, y) theo phép chiếu Web Mercator: (Tây, Nam, Đông, Bắc) độ.</summary>
        public static (double Tay, double Nam, double Dong, double Bac) TileToBoundingBox(int z, int x, int y)
        {
            double n = Math.Pow(2, z);
            static double Vi(double yy, double nn) => Math.Atan(Math.Sinh(Math.PI * (1 - 2 * yy / nn))) * 180.0 / Math.PI;
            return (x / n * 360.0 - 180.0, Vi(y + 1, n), (x + 1) / n * 360.0 - 180.0, Vi(y, n));
        }

        /// <summary>Ô nằm trọn trong vùng biển nhạy cảm (4 góc trong đa giác và không đỉnh đa giác nào lọt vào trong ô), zoom 4–12.</summary>
        public static bool IsSensitiveMarineArea(int z, int x, int y) => VungNhayCam(z, x, y);

        private static bool VungNhayCam(int z, int x, int y)
        {
            if (z < Z_NHAY_CAM_TU || z > Z_NHAY_CAM_DEN) return false;
            var (t, na, d, b) = TileToBoundingBox(z, x, y);
            if (d < 108.9 || t > 117.1 || b < 6.2 || na > 18.1) return false;   // lọc nhanh theo khung bao vùng
            if (!TrongDaGiac(t, na) || !TrongDaGiac(t, b) || !TrongDaGiac(d, na) || !TrongDaGiac(d, b)) return false;
            foreach (var (lo, la) in VUNG_NHAY_CAM) if (lo > t && lo < d && la > na && la < b) return false;
            return true;
        }

        private static bool TrongDaGiac(double lon, double lat)
        {
            bool trong = false;
            for (int i = 0, j = VUNG_NHAY_CAM.Length - 1; i < VUNG_NHAY_CAM.Length; j = i++)
            {
                var (xi, yi) = VUNG_NHAY_CAM[i]; var (xj, yj) = VUNG_NHAY_CAM[j];
                if ((yi > lat) != (yj > lat) && lon < (xj - xi) * (lat - yi) / (yj - yi) + xi) trong = !trong;
            }
            return trong;
        }

        private static async Task<byte[]?> TaiVaLuu(IHttpClientFactory hf, ILogger log, int z, int x, int y, string tep)
        {
            var http = hf.CreateClient(TEN_HTTP);
            var url = string.Format(MAU_OSM, z, x, y);
            for (int lan = 0; lan < 2; lan++)
            {
                await _gioiHan.WaitAsync();
                try
                {
                    using var r = await http.GetAsync(url);
                    if (r.IsSuccessStatusCode)
                    {
                        var du = await r.Content.ReadAsByteArrayAsync();
                        if (du.Length > 8 && du[0] == 0x89 && du[1] == 0x50)   // chữ ký PNG
                        {
                            try
                            {
                                Directory.CreateDirectory(Path.GetDirectoryName(tep)!);
                                var tam = tep + "." + Guid.NewGuid().ToString("N")[..8] + ".tmp";
                                await File.WriteAllBytesAsync(tam, du);
                                File.Move(tam, tep, true);
                            }
                            catch (Exception ex) { log.LogWarning(ex, "Không ghi được ô bản đồ {Tep}", tep); }
                            return du;
                        }
                    }
                    else if ((int)r.StatusCode is 403 or 404) { log.LogWarning("OSM trả {Ma} cho {Url}", (int)r.StatusCode, url); return null; }
                }
                catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException) { if (lan == 1) log.LogWarning("OSM lỗi {Url}: {Loi}", url, ex.Message); }
                finally { _gioiHan.Release(); }
                await Task.Delay(400);
            }
            return null;
        }

        /// <summary>Đọc ô biển; chưa có thì sinh PNG 256×256 màu #AAD3DF (byte PNG thô, zlib) và ghi ra đĩa.</summary>
        private static byte[] DocHoacSinhOBien(string tep)
        {
            try { if (File.Exists(tep)) { var c = File.ReadAllBytes(tep); if (c.Length > 8) return c; } } catch (IOException) { }
            var png = SinhPngMotMau(256, 256, 0xAA, 0xD3, 0xDF);
            try { Directory.CreateDirectory(Path.GetDirectoryName(tep)!); File.WriteAllBytes(tep, png); } catch (Exception) { }
            return png;
        }

        private static byte[] SinhPngMotMau(int w, int h, byte r, byte g, byte b)
        {
            var tho = new byte[h * (1 + w * 3)];
            for (int yy = 0, k = 0; yy < h; yy++) { tho[k++] = 0; for (int xx = 0; xx < w; xx++) { tho[k++] = r; tho[k++] = g; tho[k++] = b; } }
            using var nen = new MemoryStream();
            using (var z = new ZLibStream(nen, CompressionLevel.SmallestSize, true)) z.Write(tho, 0, tho.Length);
            using var ms = new MemoryStream();
            ms.Write(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A });
            var ihdr = new byte[13];
            GhiSo(ihdr, 0, (uint)w); GhiSo(ihdr, 4, (uint)h); ihdr[8] = 8; ihdr[9] = 2;   // 8 bit, RGB
            GhiKhoi(ms, "IHDR", ihdr); GhiKhoi(ms, "IDAT", nen.ToArray()); GhiKhoi(ms, "IEND", Array.Empty<byte>());
            return ms.ToArray();
        }

        private static void GhiSo(byte[] a, int i, uint v) { a[i] = (byte)(v >> 24); a[i + 1] = (byte)(v >> 16); a[i + 2] = (byte)(v >> 8); a[i + 3] = (byte)v; }

        private static void GhiKhoi(Stream s, string loai, byte[] du)
        {
            var dai = new byte[4]; GhiSo(dai, 0, (uint)du.Length); s.Write(dai);
            var kl = System.Text.Encoding.ASCII.GetBytes(loai); s.Write(kl); s.Write(du);
            uint crc = 0xFFFFFFFF;
            foreach (var bt in kl.Concat(du)) { crc ^= bt; for (int k = 0; k < 8; k++) crc = (crc & 1) != 0 ? 0xEDB88320 ^ (crc >> 1) : crc >> 1; }
            var c = new byte[4]; GhiSo(c, 0, crc ^ 0xFFFFFFFF); s.Write(c);
        }
    }
}
