using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.HttpOverrides;
using System.Net;

namespace BE.Helper.CapNhat
{
    /// <summary>
    /// 11/12/2026 — điểm cuối hệ thống của BE (cả khi chạy trực tiếp IIS lẫn là tiến trình con của cổng điều phối):
    ///   GET  /health   tiến trình + SQL (200 đạt / 503 lỗi) — cổng gọi khi khởi chạy bản mới và giám sát
    ///   GET  /version  phiên bản BE (+ FE / phạm vi gần nhất theo SQL) — banner «Hệ thống vừa nâng cấp»
    ///   POST /__sb/tat chỉ từ 127.0.0.1 + mã X-SB-Token của cổng → StopApplication (tắt êm, chờ lệnh dở tối đa 30 giây)
    /// Và API quản trị cập nhật /api/system/updates/… ở chế độ trực tiếp (ở chế độ cổng, cổng tự phục vụ).
    /// </summary>
    public static class HeThongDiemCuoi
    {
        public static bool LaTienTrinhCon => Environment.GetEnvironmentVariable("SB_TIEN_TRINH_CON") == "1";

        /// <summary>Gọi trước builder.Build(): tắt êm 30 giây; tiến trình con dùng chung khoá bảo vệ (cookie/phiên không mất khi đổi bản)</summary>
        public static void CauHinh(WebApplicationBuilder builder, string tenUngDung)
        {
            builder.Services.Configure<HostOptions>(o => o.ShutdownTimeout = TimeSpan.FromSeconds(30));
            var khoa = Environment.GetEnvironmentVariable("SB_KHOA_BAO_VE");
            if (LaTienTrinhCon && !string.IsNullOrWhiteSpace(khoa))
            {
                Directory.CreateDirectory(Path.Combine(khoa, tenUngDung));
                builder.Services.AddDataProtection().SetApplicationName("SmartBee-" + tenUngDung).PersistKeysToFileSystem(new DirectoryInfo(Path.Combine(khoa, tenUngDung)));
            }
        }

        private static CapNhatSql? _sql;
        private static (DateTime Luc, string? PhamVi, string? BanFE, string? BanPhatHanh) _nhoSql;

        /// <summary>Gọi NGAY sau builder.Build() (trước mọi middleware khác)</summary>
        public static void DungDau(WebApplication app)
        {
            if (LaTienTrinhCon)
                app.UseForwardedHeaders(new ForwardedHeadersOptions { ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto | ForwardedHeaders.XForwardedHost });
            _sql ??= new CapNhatSql(app.Configuration);
            var goc = app.Environment.ContentRootPath;
            app.Use(async (ctx, next) =>
            {
                var p = ctx.Request.Path.Value ?? "";
                if (HttpMethods.IsGet(ctx.Request.Method) && p.Equals("/health", StringComparison.OrdinalIgnoreCase))
                {
                    var loi = await _sql!.PingAsync(ctx.RequestAborted);
                    ctx.Response.StatusCode = loi == null ? 200 : 503;
                    ctx.Response.Headers.CacheControl = "no-store";
                    await ctx.Response.WriteAsJsonAsync(new { trangThai = loi == null ? "ok" : "loi", thanhPhan = "BE", phienBan = PhienBan(goc), pid = Environment.ProcessId, sql = loi == null ? "ok" : "loi", loi, thoiGian = DateTime.Now, chayTu = System.Diagnostics.Process.GetCurrentProcess().StartTime });
                    return;
                }
                if (HttpMethods.IsGet(ctx.Request.Method) && p.Equals("/version", StringComparison.OrdinalIgnoreCase))
                {
                    var be = PhienBan(goc);
                    if ((DateTime.Now - _nhoSql.Luc).TotalSeconds > 30)
                    {
                        try { var ht = await _sql!.HienTaiAsync(); _nhoSql = (DateTime.Now, ht?.UpdateScope, ht?.Version, ht?.Version); }
                        catch { _nhoSql = (DateTime.Now, null, null, null); }
                    }
                    ctx.Response.Headers.CacheControl = "no-store";
                    await ctx.Response.WriteAsJsonAsync(new { be, fe = (string?)null, banPhatHanh = _nhoSql.BanPhatHanh, phamVi = _nhoSql.PhamVi, cheDo = LaTienTrinhCon ? "TienTrinhCon" : "TrucTiep", canhBaoCong = CongDieuPhoi.LyDoKhongBat, dauVet = be + "|" + _nhoSql.BanPhatHanh });
                    return;
                }
                if (p.StartsWith("/__sb/", StringComparison.OrdinalIgnoreCase))
                {
                    var token = Environment.GetEnvironmentVariable("SB_TOKEN_DIEU_PHOI");
                    var ip = ctx.Connection.RemoteIpAddress;
                    if (HttpMethods.IsPost(ctx.Request.Method) && p.Equals("/__sb/tat", StringComparison.OrdinalIgnoreCase) && !string.IsNullOrEmpty(token)
                        && ip != null && IPAddress.IsLoopback(ip) && string.IsNullOrEmpty(ctx.Request.Headers["X-Forwarded-For"])
                        && System.Security.Cryptography.CryptographicOperations.FixedTimeEquals(System.Text.Encoding.UTF8.GetBytes(token), System.Text.Encoding.UTF8.GetBytes(ctx.Request.Headers["X-SB-Token"].ToString())))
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

        /// <summary>Gọi sau MapControllers(): API quản trị cập nhật ở chế độ TRỰC TIẾP (tiến trình con không map — cổng phục vụ)</summary>
        public static void GanApi(WebApplication app)
        {
            if (LaTienTrinhCon) return;
            var cfg = CapNhatCauHinh.Doc(app.Configuration, app.Environment.ContentRootPath);
            var dv = new CapNhatDichVu(cfg, _sql ?? new CapNhatSql(app.Configuration), null, app.Services.GetRequiredService<ILoggerFactory>().CreateLogger("CapNhat"))
            {
                // 11/12/2026 — cài tại chỗ: chép đè tệp gói vào chính thư mục BE này, tự khởi động lại khi có dll mới
                ThuMucUngDung = app.Environment.ContentRootPath,
                VongDoi = app.Lifetime,
            };
            CapNhatApi.Map(app, dv);
            // 12/12/2026 — triển khai tự động (khoá triển khai + duyệt / hẹn giờ + tác tử FE) — BE/Helper/CapNhat/TrienKhai*.cs
            var tk = new TrienKhaiTuDong(dv, app.Configuration, app.Services.GetRequiredService<ILoggerFactory>().CreateLogger("TrienKhai"));
            TrienKhaiApi.Map(app, tk);
            app.Lifetime.ApplicationStarted.Register(() => _ = Task.Run(async () =>
            {
                try { await dv.HoanTatSauKhoiDongAsync(); } catch { }
                try { await tk.ChayAsync(app.Lifetime.ApplicationStopping); } catch { }
            }));
        }

        public static string PhienBan(string thuMuc)
        {
            var env = Environment.GetEnvironmentVariable("SB_PHIEN_BAN");
            if (!string.IsNullOrWhiteSpace(env) && env != "?") return env;
            var pb = GoiCapNhat.DocPhienBanThanhPhan(thuMuc);
            if (pb != null) return pb;
            try { return "dll-" + File.GetLastWriteTime(typeof(HeThongDiemCuoi).Assembly.Location).ToString("yyyyMMdd-HHmmss"); } catch { return "?"; }
        }
    }
}
