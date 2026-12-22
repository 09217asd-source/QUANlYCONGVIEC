using System.Diagnostics;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using MODELS.COMMON;

namespace BE.Helper.LuuTru
{
    /// <summary>
    /// 17/12/2026 — «Môi trường .NET» (Quản trị hệ thống, CHỈ ĐỌC): theo dõi môi trường chạy + .NET trên máy chủ trước khi nâng cấp lên .NET 10.
    ///   GET /api/system/moitruong            thông tin tiến trình BE + runtime/SDK trên máy chủ + đánh giá sẵn sàng .NET 10
    ///   GET /api/system/moitruong?lamMoi=1   chạy lại dotnet --list-runtimes / --list-sdks (mặc định nhớ 5 phút)
    /// Quyền: SYS_MENU «cauhinhhethong_moitruongnetcontroller» (Xem) — admin / CapNhat:TaiKhoanQuanTri mặc định; không nhận «làm thay».
    /// Không đổi cấu hình máy chủ; lệnh dotnet chạy có timeout, try/catch; thiếu PATH (IIS) → dò C:\Program Files\dotnet\dotnet.exe.
    /// </summary>
    public static class MoiTruongNetApi
    {
        public const string MA_CHUC_NANG = "cauhinhhethong_moitruongnetcontroller";
        private static readonly object _khoa = new();
        private static (DateTime luc, object du)? _nho;

        public static void Map(WebApplication app)
        {
            var quanTri = app.Configuration.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (quanTri.Count == 0) quanTri.Add("admin");
            app.MapGet("/api/system/moitruong", async Task<IResult> (HttpContext ctx, bool? lamMoi) =>
            {
                var lamThay = ctx.Items[UyQuyenLamThayMiddleware.KHOA] != null || !string.IsNullOrEmpty(ctx.Request.Headers[UyQuyenLamThayMiddleware.HEADER].FirstOrDefault());
                var u = ctx.User.Identity?.Name?.Trim();
                bool duoc = !lamThay && (quanTri.Any(a => a!.Equals(u, StringComparison.OrdinalIgnoreCase)) || AttributePermission.CoQuyen(ctx, MA_CHUC_NANG, ActionType.XEM));
                if (!duoc) return Results.Text("Bạn chưa được phân quyền chức năng «Môi trường .NET» (nhóm Hệ thống).", "text/plain; charset=utf-8", statusCode: 403);
                try
                {
                    var data = await LayAsync(app, lamMoi == true, ctx.RequestAborted);
                    return Results.Text(System.Text.Json.JsonSerializer.Serialize(new { IsSuccess = true, Message = "", Data = data }, CapNhat.CapNhatApi.JSON), "application/json; charset=utf-8");
                }
                catch (Exception ex) { return Results.Json(new { IsSuccess = false, Message = ex.Message }, CapNhat.CapNhatApi.JSON); }
            }).RequireAuthorization();
        }

        private static async Task<object> LayAsync(WebApplication app, bool lamMoi, CancellationToken ct)
        {
            var tp = ThongTinTienTrinh(app);
            object may;
            lock (_khoa) { may = (!lamMoi && _nho.HasValue && (DateTime.UtcNow - _nho.Value.luc).TotalMinutes < 5) ? _nho.Value.du : null!; }
            if (may == null)
            {
                may = await QuetMayChuAsync(ct);
                lock (_khoa) _nho = (DateTime.UtcNow, may);
            }
            return new { UngDung = tp, MayChu = may };
        }

        private static object ThongTinTienTrinh(WebApplication app)
        {
            var p = Process.GetCurrentProcess();
            var tfm = Assembly.GetEntryAssembly()?.GetCustomAttribute<System.Runtime.Versioning.TargetFrameworkAttribute>()?.FrameworkName;
            return new
            {
                TargetFramework = tfm,
                Runtime = RuntimeInformation.FrameworkDescription,
                RuntimeVersion = Environment.Version.ToString(),
                HeDieuHanh = RuntimeInformation.OSDescription,
                KienTruc = RuntimeInformation.OSArchitecture.ToString(),
                KienTrucTienTrinh = RuntimeInformation.ProcessArchitecture.ToString(),
                MayChu = Environment.MachineName,
                Environment = app.Environment.EnvironmentName,
                GioMayChu = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"),
                MuiGio = TimeZoneInfo.Local.DisplayName,
                KhoiDong = SafeStart(p),
                UptimeGiay = (long)(DateTime.Now - SafeStart(p)).TotalSeconds,
                WorkingSetMB = Math.Round(p.WorkingSet64 / 1048576.0, 1),
                GCHeapMB = Math.Round(GC.GetTotalMemory(false) / 1048576.0, 1),
                SoLogic = Environment.ProcessorCount,
                Pid = p.Id,
                Ten = Assembly.GetEntryAssembly()?.GetName().Name,
            };
        }

        private static DateTime SafeStart(Process p) { try { return p.StartTime; } catch { return DateTime.Now; } }

        private static async Task<object> QuetMayChuAsync(CancellationToken ct)
        {
            var thuLenh = new List<string>();
            var ungVien = new List<string>();
            if (RuntimeInformation.IsOSPlatform(OSPlatform.Windows))
            {
                ungVien.Add("dotnet");
                var pf = Environment.GetEnvironmentVariable("ProgramFiles") ?? @"C:\Program Files";
                ungVien.Add(Path.Combine(pf, "dotnet", "dotnet.exe"));
                ungVien.Add(@"C:\Program Files\dotnet\dotnet.exe");
                ungVien.Add(@"C:\Program Files (x86)\dotnet\dotnet.exe");
            }
            else { ungVien.Add("dotnet"); ungVien.Add("/usr/share/dotnet/dotnet"); ungVien.Add("/usr/local/share/dotnet/dotnet"); ungVien.Add("/usr/lib/dotnet/dotnet"); }

            string? runtimesTho = null, sdksTho = null, dungLenh = null; string? loi = null;
            foreach (var u in ungVien.Distinct(StringComparer.OrdinalIgnoreCase))
            {
                if (u.Contains(Path.DirectorySeparatorChar) && !File.Exists(u)) { thuLenh.Add(u + " — không có tệp"); continue; }
                var (okR, rr) = await ChayAsync(u, "--list-runtimes", ct);
                if (!okR) { thuLenh.Add(u + " — " + rr); loi = rr; continue; }
                var (okS, ss) = await ChayAsync(u, "--list-sdks", ct);
                runtimesTho = rr; sdksTho = okS ? ss : ""; dungLenh = u; thuLenh.Add(u + " — chạy được"); loi = null; break;
            }

            var runtimes = new List<object>(); var sdks = new List<object>();
            string nguon = "lenh";
            if (runtimesTho != null)
            {
                foreach (var d in runtimesTho.Split('\n', StringSplitOptions.RemoveEmptyEntries))
                {
                    var m = Regex.Match(d.Trim(), @"^(\S+)\s+(\S+)\s+\[(.+)\]$");
                    if (m.Success) runtimes.Add(new { Ten = m.Groups[1].Value, PhienBan = m.Groups[2].Value, DuongDan = m.Groups[3].Value });
                }
                foreach (var d in (sdksTho ?? "").Split('\n', StringSplitOptions.RemoveEmptyEntries))
                {
                    var m = Regex.Match(d.Trim(), @"^(\S+)\s+\[(.+)\]$");
                    if (m.Success) sdks.Add(new { PhienBan = m.Groups[1].Value, DuongDan = m.Groups[2].Value });
                }
            }
            else
            {
                // Dự phòng: đọc thư mục cài đặt (IIS thường thiếu PATH / quyền chạy lệnh)
                nguon = "thumuc";
                foreach (var goc in new[] { Path.Combine(Environment.GetEnvironmentVariable("ProgramFiles") ?? @"C:\Program Files", "dotnet"), "/usr/share/dotnet", "/usr/lib/dotnet", "/usr/local/share/dotnet" }.Distinct())
                {
                    try
                    {
                        var sh = Path.Combine(goc, "shared"); if (!Directory.Exists(sh)) continue;
                        foreach (var fw in Directory.GetDirectories(sh))
                            foreach (var v in Directory.GetDirectories(fw))
                                runtimes.Add(new { Ten = Path.GetFileName(fw), PhienBan = Path.GetFileName(v), DuongDan = fw });
                        var sd = Path.Combine(goc, "sdk");
                        if (Directory.Exists(sd)) foreach (var v in Directory.GetDirectories(sd)) { var n = Path.GetFileName(v); if (Regex.IsMatch(n, @"^\d")) sdks.Add(new { PhienBan = n, DuongDan = sd }); }
                    }
                    catch { }
                }
            }

            bool Co(string ten, int major) => runtimes.Any(r =>
            {
                var t = r.GetType(); var tn = (string)t.GetProperty("Ten")!.GetValue(r)!; var pb = (string)t.GetProperty("PhienBan")!.GetValue(r)!;
                return tn == ten && pb.StartsWith(major + ".");
            });
            bool coCore10 = Co("Microsoft.NETCore.App", 10), coAsp10 = Co("Microsoft.AspNetCore.App", 10);
            bool sdk10 = sdks.Any(s => ((string)s.GetType().GetProperty("PhienBan")!.GetValue(s)!).StartsWith("10."));
            string trangThai = coCore10 && coAsp10 ? "SAN_SANG" : (runtimes.Count == 0 ? "KHONG_XAC_DINH" : "CHUA_CAI");
            string loiNhan = trangThai switch
            {
                "SAN_SANG" => "Máy chủ đã có .NET 10 Runtime + ASP.NET Core 10 — sẵn sàng nâng cấp. Vẫn nên cài/kiểm .NET 10 Hosting Bundle (IIS) và thử trên bản sao DEV trước khi đổi code.",
                "CHUA_CAI" => "Chưa có đủ .NET 10 trên máy chủ (" + (coCore10 ? "" : "thiếu Microsoft.NETCore.App 10.x ") + (coAsp10 ? "" : "thiếu Microsoft.AspNetCore.App 10.x") + "). Cài .NET 10 Hosting Bundle (gồm Runtime + ASP.NET Core Runtime + IIS Module) rồi khởi động lại IIS TRƯỚC khi nâng cấp code; có thể cài song song, không ảnh hưởng bản 8.",
                _ => "Không đọc được danh sách .NET trên máy chủ (" + (loi ?? "không tìm thấy dotnet") + "). Có thể IIS thiếu PATH hoặc quyền chạy lệnh — kiểm tra bằng «dotnet --list-runtimes» trực tiếp trên máy chủ."
            };
            return new
            {
                Nguon = nguon, LenhDung = dungLenh, DaThu = thuLenh, Loi = loi,
                Runtimes = runtimes, Sdks = sdks,
                Co10 = new { NetCore = coCore10, AspNetCore = coAsp10, Sdk = sdk10 },
                TrangThai = trangThai, LoiNhan = loiNhan,
                LuuY = "Máy chủ chỉ cần Runtime + Hosting Bundle (SDK không bắt buộc). Hosting Bundle còn có ASP.NET Core Module cho IIS — màn này chỉ nhận ra qua Runtime ASP.NET Core 10.",
                DoLuc = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
            };
        }

        private static async Task<(bool ok, string kq)> ChayAsync(string exe, string arg, CancellationToken ct)
        {
            try
            {
                var psi = new ProcessStartInfo(exe, arg) { RedirectStandardOutput = true, RedirectStandardError = true, UseShellExecute = false, CreateNoWindow = true };
                using var p = Process.Start(psi); if (p == null) return (false, "không khởi chạy được");
                using var cts = CancellationTokenSource.CreateLinkedTokenSource(ct); cts.CancelAfter(TimeSpan.FromSeconds(6));
                var o = p.StandardOutput.ReadToEndAsync(cts.Token); var e = p.StandardError.ReadToEndAsync(cts.Token);
                try { await p.WaitForExitAsync(cts.Token); }
                catch (OperationCanceledException) { try { p.Kill(true); } catch { } return (false, "quá thời gian chờ (6 giây)"); }
                var ra = await o; var er = await e;
                return p.ExitCode == 0 && !string.IsNullOrWhiteSpace(ra) ? (true, ra) : (false, "lỗi " + p.ExitCode + (string.IsNullOrWhiteSpace(er) ? "" : ": " + er.Trim()));
            }
            catch (Exception ex) { return (false, ex.Message); }
        }
    }
}
