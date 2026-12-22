using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Server.Kestrel.Core;
using Microsoft.IdentityModel.Tokens;
using System.Text;
using Yarp.ReverseProxy.Configuration;
using Yarp.ReverseProxy.Model;

namespace BE.Helper.CapNhat
{
    /// <summary>
    /// 11/12/2026 — CỔNG ĐIỀU PHỐI (chạy chính BE.dll, KHÔNG Windows Service / Docker / phần mềm phụ):
    ///   IIS (hoặc Kestrel) chạy BE.dll ở chế độ cổng → cổng tự sinh tiến trình con BE + FE từ App_Data/Releases/&lt;bản&gt;/ (127.0.0.1:56xx)
    ///   và chuyển mọi lệnh qua Yarp.ReverseProxy: tên miền CapNhat:HostBE + đường dẫn CapNhat:DuongDanBE → BE, còn lại → FE.
    ///   Cổng tự phục vụ /health, /version, /api/system/updates/… (quản trị cập nhật). Bật: appsettings "CapNhat:CheDo": "CongDieuPhoi"
    ///   hoặc tham số --cong-dieu-phoi hoặc biến môi trường SB_CONG_DIEU_PHOI=1. Tiến trình con (SB_TIEN_TRINH_CON=1) không bao giờ vào chế độ này.
    /// </summary>
    public static class CongDieuPhoi
    {
        /// <summary>12/12/2026 — đã cấu hình bật cổng nhưng KHÔNG bật (chưa có bản dựng sẵn) → lý do; /version hiện «canhBaoCong». null = bình thường.</summary>
        public static string? LyDoKhongBat { get; private set; }

        private static IConfiguration DocCauHinhThuMucChay() => new ConfigurationBuilder().SetBasePath(AppContext.BaseDirectory).AddJsonFile("appsettings.json", true)
            .AddJsonFile($"appsettings.{Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") ?? "Production"}.json", true).Build();

        public static bool BatCheDo(string[] args)
        {
            if (HeThongDiemCuoi.LaTienTrinhCon) return false;
            bool muon;
            IConfiguration? conf = null;
            try { conf = DocCauHinhThuMucChay(); } catch { }
            if (args.Any(a => a.Equals("--cong-dieu-phoi", StringComparison.OrdinalIgnoreCase))) muon = true;
            else if (Environment.GetEnvironmentVariable("SB_CONG_DIEU_PHOI") == "1") muon = true;
            else muon = conf != null && CapNhatCauHinh.LaCheDoCong(conf["CapNhat:CheDo"]);
            if (!muon) return false;
            // 12/12/2026 (sự cố PROD 12/12 00:31–01:41): bật cổng khi CHƯA có bản dựng sẵn → cổng tự chép cả BE + FE trong lúc IIS chờ,
            //   bị IIS khởi động lại giữa chừng, mọi người nhận 503. Nay: chưa có bản sẵn sàng thì KHÔNG bật — BE chạy như thường (an toàn),
            //   người quản trị dựng bản gốc trước bằng: dotnet BE.dll --dung-ban-goc
            try
            {
                var cfg = CapNhatCauHinh.Doc(conf ?? new ConfigurationBuilder().Build(), AppContext.BaseDirectory);
                var ban = BanSanSang(cfg);
                if (ban != null) return true;
                LyDoKhongBat = "Đã cấu hình cổng điều phối nhưng chưa có bản dựng sẵn trong " + cfg.ThuMucBan
                    + " → BE chạy chế độ thường. Dựng bản gốc trước: dotnet BE.dll --dung-ban-goc (xem HuongDan_CapNhat_KhongGianDoan_11-12.md).";
            }
            catch (Exception ex) { LyDoKhongBat = "Không kiểm được bản dựng sẵn (" + ex.Message + ") → BE chạy chế độ thường."; }
            try { Console.Error.WriteLine("[CapNhat] " + LyDoKhongBat); } catch { }
            return false;
        }

        /// <summary>Bản phát hành dựng XONG (có .sbfiles.json + BE/BE.dll + FE/FE.dll). Ưu tiên bản trong tệp trạng thái, rồi bản mới nhất.</summary>
        public static string? BanSanSang(CapNhatCauHinh cfg)
        {
            static bool Du(string d) => File.Exists(Path.Combine(d, GoiCapNhat.TEP_DANH_SACH)) && File.Exists(Path.Combine(d, "BE", "BE.dll")) && File.Exists(Path.Combine(d, "FE", "FE.dll"));
            if (!Directory.Exists(cfg.ThuMucBan)) return null;
            return Directory.EnumerateDirectories(cfg.ThuMucBan).Where(Du).OrderByDescending(d => Directory.GetLastWriteTimeUtc(d)).FirstOrDefault();
        }

        /// <summary>Thư mục bản dựng dở (không có .sbfiles.json) — xoá AN TOÀN (gặp junction chỉ gỡ liên kết, không đụng tệp người dùng).</summary>
        public static List<string> DonBanDoDang(CapNhatCauHinh cfg, Action<string> ghi, string? tru = null)
        {
            var ds = new List<string>();
            if (!Directory.Exists(cfg.ThuMucBan)) return ds;
            foreach (var d in Directory.EnumerateDirectories(cfg.ThuMucBan))
            {
                if (tru != null && Path.GetFullPath(d).TrimEnd('\\', '/').Equals(Path.GetFullPath(tru).TrimEnd('\\', '/'), StringComparison.OrdinalIgnoreCase)) continue;
                if (File.Exists(Path.Combine(d, GoiCapNhat.TEP_DANH_SACH))) continue;
                try { GoiCapNhat.XoaAnToan(d); ds.Add(d); ghi("  · đã xoá bản dựng dở: " + d); }
                catch (Exception ex) { ghi("  · KHÔNG xoá được " + d + ": " + ex.Message); }
            }
            return ds;
        }

        /// <summary>
        /// 12/12/2026 — dòng lệnh (chạy trên máy chủ, PowerShell quản trị, trong thư mục site BE):
        ///   dotnet BE.dll --dung-ban-goc        dọn bản dở dang + dựng bản gốc goc-yyyyMMdd-HHmm (BE = thư mục này / CapNhat:NenBE, FE = CapNhat:NenFE) + ghi SystemReleases là bản hiện tại
        ///   dotnet BE.dll --don-ban-do-dang     chỉ dọn các thư mục bản dựng dở (vd sau lần bật cổng lỗi)
        /// Không đụng IIS, không đổi cấu hình; BE đang chạy vẫn phục vụ bình thường.
        /// </summary>
        public static async Task<int> DongLenhAsync(string[] args)
        {
            void G(string s) => Console.WriteLine(s);
            var conf = DocCauHinhThuMucChay();
            var cfg = CapNhatCauHinh.Doc(conf, AppContext.BaseDirectory);
            G("Thư mục quản lý: " + cfg.ThuMucGoc);
            foreach (var t in cfg.DamBaoThuMuc()) if (!t.GhiDuoc) { Console.Error.WriteLine($"Lỗi: không ghi được {t.DuongDan}: {t.Loi}"); return 2; }
            G("Dọn bản dựng dở…");
            var don = DonBanDoDang(cfg, G);
            G($"  {don.Count} thư mục đã dọn.");
            if (args[0].Equals("--don-ban-do-dang", StringComparison.OrdinalIgnoreCase)) return 0;

            var nenBE = cfg.NenBE ?? AppContext.BaseDirectory.TrimEnd('\\', '/');
            if (string.IsNullOrWhiteSpace(cfg.NenFE) || !File.Exists(Path.Combine(cfg.NenFE, "FE.dll"))) { Console.Error.WriteLine("Lỗi: «CapNhat:NenFE» phải là thư mục FE đang chạy (có FE.dll). Hiện: " + (cfg.NenFE ?? "(trống)")); return 2; }
            if (!File.Exists(Path.Combine(nenBE, "BE.dll"))) { Console.Error.WriteLine("Lỗi: không thấy BE.dll trong " + nenBE); return 2; }
            var sql = new CapNhatSql(conf);
            var loiSql = await sql.KiemAsync();
            if (loiSql != null) { Console.Error.WriteLine("Lỗi SQL: " + loiSql); return 2; }

            var pb = "goc-" + DateTime.Now.ToString("yyyyMMdd-HHmm");
            G($"Dựng bản gốc {pb}: BE từ {nenBE}, FE từ {cfg.NenFE} (vài phút với FE lớn — BE đang chạy vẫn phục vụ bình thường)…");
            var dongHo = System.Diagnostics.Stopwatch.StartNew();
            GoiCapNhat.KetQuaDung kq;
            try { kq = GoiCapNhat.DungBan(cfg, pb, new Dictionary<string, string> { ["BE"] = nenBE, ["FE"] = cfg.NenFE! }, null, null, G, CancellationToken.None); }
            catch (Exception ex)
            {
                Console.Error.WriteLine("Lỗi dựng bản: " + ex.Message);
                DonBanDoDang(cfg, G);
                return 1;
            }
            G($"Xong {kq.TepNen:N0} tệp trong {dongHo.Elapsed.TotalSeconds:N0} giây → {kq.ThuMuc}");
            var id = await sql.ThemAsync(new BanPhatHanh { Version = pb, UpdateScope = PhamVi.FullStack, HasBackend = true, HasFrontend = true, Status = TrangThaiBan.Active, ReleaseFolder = kq.ThuMuc, ReleaseNotes = $"Bản gốc dựng bằng dòng lệnh từ {nenBE} + {cfg.NenFE}", CreatedBy = "cli:" + Environment.UserName }, null);
            await sql.DatHienTaiAsync(id, "cli:" + Environment.UserName, null);
            G($"Đã ghi SystemReleases #{id} = bản hiện tại.");
            G("Bước tiếp: bật \"CheDo\": \"CongDieuPhoi\" trong appsettings.json của BE rồi Recycle app pool BE (xem hướng dẫn).");
            return 0;
        }

        public static void Chay(string[] args)
        {
            var builder = WebApplication.CreateBuilder(args.Where(a => !a.Equals("--cong-dieu-phoi", StringComparison.OrdinalIgnoreCase)).ToArray());
            builder.Logging.ClearProviders();
            builder.Logging.AddLog4Net();
            builder.Services.Configure<HostOptions>(o => o.ShutdownTimeout = TimeSpan.FromSeconds(30));
            // gói .zip lớn + tệp người dùng tải lên đi qua cổng: không giới hạn ở cổng (tiến trình con tự giới hạn)
            builder.Services.Configure<KestrelServerOptions>(o => o.Limits.MaxRequestBodySize = null);
            builder.Services.Configure<IISServerOptions>(o => o.MaxRequestBodySize = null);
            builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(o =>
            {
                o.TokenValidationParameters = new TokenValidationParameters
                {
                    ValidateIssuer = true, ValidateAudience = true, ValidateLifetime = true, ValidateIssuerSigningKey = true,
                    ValidIssuer = builder.Configuration["Jwt:Issuer"], ValidAudience = builder.Configuration["Jwt:Issuer"],
                    IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(builder.Configuration["Jwt:Key"]!)),
                };
            });
            builder.Services.AddAuthorization();
            var cfg = CapNhatCauHinh.Doc(builder.Configuration, builder.Environment.ContentRootPath);
            cfg.DamBaoThuMuc();
            var (r0, c0) = BoDieuPhoi.DungCauHinh(cfg, null, null);
            builder.Services.AddReverseProxy().LoadFromMemory(r0, c0);

            var app = builder.Build();
            var log = app.Services.GetRequiredService<ILoggerFactory>().CreateLogger("CongDieuPhoi");
            var dp = new BoDieuPhoi(cfg, app.Services.GetRequiredService<InMemoryConfigProvider>(), log);
            dp.Nap();
            var sql = new CapNhatSql(app.Configuration);
            var dv = new CapNhatDichVu(cfg, sql, dp, log);

            app.UseWebSockets();
            app.UseRouting();
            app.UseAuthentication();
            app.UseAuthorization();

            // /health + /version của CẢ hệ thống (cổng + BE + FE)
            app.MapGet("/health", async (HttpContext ctx) =>
            {
                var loiSql = await sql.PingAsync(ctx.RequestAborted);
                var be = await dp.HealthAsync(dp.TT.BE?.Cong ?? 0); var fe = await dp.HealthAsync(dp.TT.FE?.Cong ?? 0);
                bool ok = loiSql == null && be.Ok && fe.Ok;
                ctx.Response.Headers.CacheControl = "no-store";
                return Results.Json(new
                {
                    trangThai = ok ? "ok" : "loi", cheDo = "CongDieuPhoi", pid = Environment.ProcessId, sql = loiSql == null ? "ok" : loiSql,
                    be = new { dat = be.Ok, dp.TT.BE?.Pid, dp.TT.BE?.Cong, dp.TT.BE?.PhienBan, loi = be.ChiTiet },
                    fe = new { dat = fe.Ok, dp.TT.FE?.Pid, dp.TT.FE?.Cong, dp.TT.FE?.PhienBan, loi = fe.ChiTiet },
                    banPhatHanh = dp.TT.PhienBanBan, dangCapNhat = dv.DangBan,
                }, statusCode: ok ? 200 : 503);
            }).WithOrder(-10);
            app.MapGet("/version", (HttpContext ctx) =>
            {
                ctx.Response.Headers.CacheControl = "no-store";
                return Results.Json(new { be = dp.TT.BE?.PhienBan, fe = dp.TT.FE?.PhienBan, banPhatHanh = dp.TT.PhienBanBan, phamVi = dp.TT.PhamViGanNhat, capNhatLuc = dp.TT.CapNhatLuc, cheDo = "CongDieuPhoi", dauVet = $"{dp.TT.BE?.PhienBan}|{dp.TT.FE?.PhienBan}" });
            }).WithOrder(-10);
            app.Map("/__sb/{**x}", () => Results.NotFound()).WithOrder(-10);   // lệnh nội bộ tiến trình con không được đi qua cổng
            CapNhatApi.Map(app, dv);

            app.MapReverseProxy(p =>
            {
                p.Use(async (ctx, next) =>
                {
                    var f = ctx.GetReverseProxyFeature();
                    if (f.AvailableDestinations.Count == 0)
                    {
                        ctx.Response.StatusCode = 503;
                        ctx.Response.Headers.RetryAfter = "5";
                        ctx.Response.ContentType = "text/html; charset=utf-8";
                        await ctx.Response.WriteAsync("<!doctype html><meta charset=utf-8><meta http-equiv=refresh content=5><title>SmartBee</title><body style='font-family:system-ui;display:flex;align-items:center;justify-content:center;height:90vh;color:#35445c'><div style='text-align:center'><h2>Hệ thống đang khởi động</h2><p>Trang tự tải lại sau 5 giây…</p></div></body>");
                        return;
                    }
                    await next();
                });
            });

            var huyGiamSat = new CancellationTokenSource();
            app.Lifetime.ApplicationStarted.Register(() => Task.Run(async () =>
            {
                await dv.KhoiDongCongAsync(app.Environment.ContentRootPath);
                _ = dv.GiamSatAsync(huyGiamSat.Token);
            }));
            app.Lifetime.ApplicationStopping.Register(() =>
            {
                huyGiamSat.Cancel();
                dp.Luu();
                if (!cfg.GiuTienTrinhConKhiTat)
                {
                    var tat = new[] { dp.TT.BE, dp.TT.FE }.Select(t => dp.TatEmAsync(t, s => log.LogInformation("{S}", s), choXa: false)).ToArray();
                    Task.WaitAll(tat, TimeSpan.FromSeconds(40));
                }
                // mặc định GIỮ tiến trình con: IIS tái chế cổng → cổng mới nhận lại (trangthai-dieuphoi.json), người dùng không bị gián đoạn
            });
            app.Run();
        }
    }
}
