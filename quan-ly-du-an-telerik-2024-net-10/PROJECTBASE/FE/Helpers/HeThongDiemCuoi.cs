using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.HttpOverrides;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace FE.Helpers
{
    /// <summary>
    /// 11/12/2026 — điểm cuối hệ thống của FE cho cập nhật không gián đoạn (cổng điều phối: PROJECTBASE/BE/Helper/CapNhat/):
    ///   GET  /health   tiến trình FE (cổng gọi khi khởi chạy bản mới / giám sát)
    ///   GET  /version  phiên bản FE + BE (chạy trực tiếp IIS; ở chế độ cổng, cổng tự trả) — banner «Hệ thống vừa nâng cấp» (sb-phienban-moi.js)
    ///   POST /__sb/tat chỉ 127.0.0.1 + X-SB-Token của cổng → tắt êm
    /// Tiến trình con (SB_TIEN_TRINH_CON=1): đọc X-Forwarded-*, khoá bảo vệ cookie dùng chung mọi bản, thông tin đăng nhập «&lt;user&gt;_info»
    /// có bản dự phòng mã hoá trên đĩa → đổi bản FE người dùng KHÔNG phải đăng nhập lại.
    /// </summary>
    public static class HeThongDiemCuoi
    {
        public static bool LaTienTrinhCon => Environment.GetEnvironmentVariable("SB_TIEN_TRINH_CON") == "1";
        private static IDataProtector? _baoVe;
        private static string? _thuMucPhien;

        public static void CauHinh(WebApplicationBuilder builder)
        {
            builder.Services.Configure<HostOptions>(o => o.ShutdownTimeout = TimeSpan.FromSeconds(30));
            var khoa = Environment.GetEnvironmentVariable("SB_KHOA_BAO_VE");
            if (LaTienTrinhCon && !string.IsNullOrWhiteSpace(khoa))
            {
                Directory.CreateDirectory(Path.Combine(khoa, "FE"));
                builder.Services.AddDataProtection().SetApplicationName("SmartBee-FE").PersistKeysToFileSystem(new DirectoryInfo(Path.Combine(khoa, "FE")));
                _thuMucPhien = Path.Combine(khoa, "FE-phien");
                Directory.CreateDirectory(_thuMucPhien);
            }
            else if (MODELS.COMMON.TaiChoTep.ChayTrongIIS)
            {
                // 11/12/2026 — CÀI TẠI CHỖ: FE tự khởi động lại khi cài tệp dll mới → giữ phiên đăng nhập (token BE) ra tệp mã hoá trong App_Data
                // (khoá DataProtection mặc định của IIS đã bền qua lần khởi động — không đổi nơi lưu khoá để không đăng xuất mọi người).
                try { _thuMucPhien = Path.Combine(builder.Environment.ContentRootPath, "App_Data", "FE-phien"); Directory.CreateDirectory(_thuMucPhien); }
                catch { _thuMucPhien = null; }
            }
        }

        public static void DungDau(WebApplication app)
        {
            if (LaTienTrinhCon)
                app.UseForwardedHeaders(new ForwardedHeadersOptions { ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto | ForwardedHeaders.XForwardedHost });
            if (_thuMucPhien != null) _baoVe = app.Services.GetRequiredService<IDataProtectionProvider>().CreateProtector("SB.PhienFE.v1");
            var goc = app.Environment.ContentRootPath;
            app.Use(async (ctx, next) =>
            {
                var p = ctx.Request.Path.Value ?? "";
                if (HttpMethods.IsGet(ctx.Request.Method) && p.Equals("/health", StringComparison.OrdinalIgnoreCase))
                {
                    ctx.Response.Headers.CacheControl = "no-store";
                    await ctx.Response.WriteAsJsonAsync(new { trangThai = "ok", thanhPhan = "FE", phienBan = PhienBan(goc), pid = Environment.ProcessId, thoiGian = DateTime.Now });
                    return;
                }
                if (HttpMethods.IsGet(ctx.Request.Method) && p.Equals("/version", StringComparison.OrdinalIgnoreCase))
                {
                    var fe = PhienBan(goc);
                    var be = await PhienBanBE(app.Configuration);
                    ctx.Response.Headers.CacheControl = "no-store";
                    await ctx.Response.WriteAsJsonAsync(new { be = be.Be, fe, banPhatHanh = be.Ban, phamVi = be.PhamVi, cheDo = LaTienTrinhCon ? "TienTrinhCon" : "TrucTiep", dauVet = be.Be + "|" + fe + "|" + be.Ban });
                    return;
                }
                if (p.StartsWith("/__sb/", StringComparison.OrdinalIgnoreCase))
                {
                    var token = Environment.GetEnvironmentVariable("SB_TOKEN_DIEU_PHOI");
                    var ip = ctx.Connection.RemoteIpAddress;
                    if (HttpMethods.IsPost(ctx.Request.Method) && p.Equals("/__sb/tat", StringComparison.OrdinalIgnoreCase) && !string.IsNullOrEmpty(token)
                        && ip != null && IPAddress.IsLoopback(ip) && string.IsNullOrEmpty(ctx.Request.Headers["X-Forwarded-For"])
                        && CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(token), Encoding.UTF8.GetBytes(ctx.Request.Headers["X-SB-Token"].ToString())))
                    {
                        ctx.Response.StatusCode = 202;
                        await ctx.Response.WriteAsync("dang-tat");
                        _ = Task.Run(async () => { await Task.Delay(200); ctx.RequestServices.GetRequiredService<IHostApplicationLifetime>().StopApplication(); });
                        return;
                    }
                    ctx.Response.StatusCode = 404;
                    return;
                }
                await next();
            });
        }

        public static string PhienBan(string thuMuc)
        {
            var env = Environment.GetEnvironmentVariable("SB_PHIEN_BAN");
            if (!string.IsNullOrWhiteSpace(env) && env != "?") return env;
            try
            {
                var tep = Path.Combine(thuMuc, "phienban.json");
                if (File.Exists(tep)) { using var d = JsonDocument.Parse(File.ReadAllText(tep)); if (d.RootElement.TryGetProperty("phienBan", out var pb)) return pb.GetString() ?? "?"; }
                return "dll-" + File.GetLastWriteTime(typeof(HeThongDiemCuoi).Assembly.Location).ToString("yyyyMMdd-HHmmss");
            }
            catch { return "?"; }
        }

        private static (DateTime Luc, string? Be, string? Ban, string? PhamVi) _nhoBE;
        private static async Task<(string? Be, string? Ban, string? PhamVi)> PhienBanBE(IConfiguration cfg)
        {
            if ((DateTime.Now - _nhoBE.Luc).TotalSeconds < 30) return (_nhoBE.Be, _nhoBE.Ban, _nhoBE.PhamVi);
            string? be = null, ban = null, pv = null;
            try
            {
                var goc = cfg["BEUrl"];
                if (!string.IsNullOrWhiteSpace(goc))
                {
                    using var c = Common.TaoClient(); c.Timeout = TimeSpan.FromSeconds(3);
                    using var d = JsonDocument.Parse(await c.GetStringAsync(new Uri(new Uri(goc), "../version")));
                    string? S(string k) => d.RootElement.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.String ? v.GetString() : null;
                    be = S("be"); ban = S("banPhatHanh"); pv = S("phamVi");
                }
            }
            catch { }
            _nhoBE = (DateTime.Now, be, ban, pv);
            return (be, ban, pv);
        }

        // ───────── thông tin đăng nhập dự phòng (chỉ tiến trình con của cổng) ─────────
        private static string TepPhien(string khoa) => Path.Combine(_thuMucPhien!, Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(khoa))).ToLowerInvariant() + ".bin");

        public static void GhiPhien(string khoa, string giaTri, DateTime hetHan)
        {
            if (_baoVe == null || _thuMucPhien == null) return;
            try { File.WriteAllBytes(TepPhien(khoa), _baoVe.Protect(Encoding.UTF8.GetBytes(hetHan.Ticks + "\n" + giaTri))); } catch { }
        }

        public static (string GiaTri, DateTime HetHan)? DocPhien(string khoa)
        {
            if (_baoVe == null || _thuMucPhien == null) return null;
            try
            {
                var tep = TepPhien(khoa);
                if (!File.Exists(tep)) return null;
                var s = Encoding.UTF8.GetString(_baoVe.Unprotect(File.ReadAllBytes(tep)));
                var i = s.IndexOf('\n');
                var het = new DateTime(long.Parse(s.Substring(0, i)));
                if (het <= DateTime.Now) { File.Delete(tep); return null; }
                return (s.Substring(i + 1), het);
            }
            catch { return null; }
        }

        public static void XoaPhien(string khoa)
        {
            if (_thuMucPhien == null) return;
            try { File.Delete(TepPhien(khoa)); } catch { }
        }
    }
}
