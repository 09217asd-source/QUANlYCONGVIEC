using System.Diagnostics;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.Json.Serialization;
using Yarp.ReverseProxy.Configuration;
using Yarp.ReverseProxy.Forwarder;

namespace BE.Helper.CapNhat
{
    /// <summary>Một tiến trình con đang phục vụ (BE hoặc FE)</summary>
    public sealed class TienTrinhCon
    {
        public string ThanhPhan { get; set; } = "";
        public int Pid { get; set; }
        public int Cong { get; set; }
        public string ThuMuc { get; set; } = "";
        public string PhienBan { get; set; } = "";
        public DateTime BatDau { get; set; }
        [JsonIgnore] public Process? P { get; set; }
        [JsonIgnore] public int LoiLienTiep { get; set; }
        public string DiaChi => $"http://127.0.0.1:{Cong}/";
    }

    /// <summary>Trạng thái lưu đĩa (App_Data/Releases/trangthai-dieuphoi.json) — cổng khởi động lại (IIS tái chế) thì nhận lại tiến trình con còn sống, không gián đoạn</summary>
    public sealed class TrangThaiDieuPhoi
    {
        public int? ReleaseId { get; set; }
        public string? PhienBanBan { get; set; }
        public string? PhamViGanNhat { get; set; }
        public DateTime? CapNhatLuc { get; set; }
        public string Token { get; set; } = "";
        public TienTrinhCon? BE { get; set; }
        public TienTrinhCon? FE { get; set; }
    }

    /// <summary>
    /// 11/12/2026 — BỘ ĐIỀU PHỐI TIẾN TRÌNH trong cổng (BE.dll --cong-dieu-phoi): tự sinh tiến trình con BE/FE từ thư mục bản (cổng nội bộ 127.0.0.1),
    /// chờ /health, chuyển luồng YARP (InMemoryConfigProvider) rồi tắt êm bản cũ (/__sb/tat + chờ xả). Không Windows Service, không Docker.
    /// </summary>
    public sealed class BoDieuPhoi
    {
        private readonly CapNhatCauHinh _cfg;
        private readonly InMemoryConfigProvider _proxy;
        private readonly ILogger _log;
        private readonly object _khoa = new();
        private static readonly HttpClient _http = new(new SocketsHttpHandler { UseProxy = false, PooledConnectionLifetime = TimeSpan.FromMinutes(1) }) { Timeout = TimeSpan.FromSeconds(8) };
        public TrangThaiDieuPhoi TT { get; private set; } = new();

        public BoDieuPhoi(CapNhatCauHinh cfg, InMemoryConfigProvider proxy, ILogger log) { _cfg = cfg; _proxy = proxy; _log = log; }

        // ───────────────────────── trạng thái đĩa ─────────────────────────
        public void Nap()
        {
            try { if (File.Exists(_cfg.TepTrangThai)) TT = JsonSerializer.Deserialize<TrangThaiDieuPhoi>(File.ReadAllText(_cfg.TepTrangThai)) ?? new(); }
            catch (Exception ex) { _log.LogWarning(ex, "Không đọc được {Tep}", _cfg.TepTrangThai); TT = new(); }
            if (string.IsNullOrEmpty(TT.Token)) TT.Token = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        }

        public void Luu()
        {
            lock (_khoa)
            {
                Directory.CreateDirectory(Path.GetDirectoryName(_cfg.TepTrangThai)!);
                var tam = _cfg.TepTrangThai + ".tmp";
                File.WriteAllText(tam, JsonSerializer.Serialize(TT, new JsonSerializerOptions { WriteIndented = true }));
                File.Move(tam, _cfg.TepTrangThai, true);
            }
        }

        // ───────────────────────── YARP ─────────────────────────
        public static (IReadOnlyList<RouteConfig> Routes, IReadOnlyList<ClusterConfig> Clusters) DungCauHinh(CapNhatCauHinh cfg, TienTrinhCon? be, TienTrinhCon? fe)
        {
            var giuHost = new[] { new Dictionary<string, string> { ["RequestHeaderOriginalHost"] = "true" } };
            var routes = new List<RouteConfig>();
            if (cfg.HostBE.Length > 0)
                routes.Add(new RouteConfig { RouteId = "be-host", ClusterId = "be", Order = 50, Match = new RouteMatch { Hosts = cfg.HostBE, Path = "/{**catch-all}" }, Transforms = giuHost });
            for (int i = 0; i < cfg.DuongDanBE.Length; i++)
                routes.Add(new RouteConfig { RouteId = "be-path-" + i, ClusterId = "be", Order = 60, Match = new RouteMatch { Path = cfg.DuongDanBE[i].TrimEnd('/') + "/{**catch-all}" }, Transforms = giuHost });
            routes.Add(new RouteConfig { RouteId = "fe", ClusterId = "fe", Order = 100, Match = new RouteMatch { Path = "/{**catch-all}" }, Transforms = giuHost });
            ClusterConfig Cum(string id, TienTrinhCon? t) => new()
            {
                ClusterId = id,
                Destinations = t == null ? new Dictionary<string, DestinationConfig>() : new Dictionary<string, DestinationConfig> { [id + "-" + t.Cong] = new DestinationConfig { Address = t.DiaChi } },
                HttpRequest = new ForwarderRequestConfig { ActivityTimeout = TimeSpan.FromMinutes(15) },
            };
            return (routes, new[] { Cum("be", be), Cum("fe", fe) });
        }

        /// <summary>Chuyển luồng nguyên tử: lệnh MỚI đi bản mới ngay; lệnh đang chạy ở bản cũ chạy tiếp (YARP giữ kết nối cũ) — sau đó mới tắt êm bản cũ.</summary>
        public void ChuyenLuong(TienTrinhCon? be, TienTrinhCon? fe)
        {
            lock (_khoa)
            {
                var (r, c) = DungCauHinh(_cfg, be, fe);
                _proxy.Update(r, c);
                TT.BE = be; TT.FE = fe;
            }
            Luu();
        }

        // ───────────────────────── tiến trình con ─────────────────────────
        private string TimDotnet()
        {
            if (!string.IsNullOrWhiteSpace(_cfg.DotnetPath)) return _cfg.DotnetPath!;
            var p = Environment.ProcessPath;
            if (p != null && Path.GetFileNameWithoutExtension(p).Equals("dotnet", StringComparison.OrdinalIgnoreCase)) return p;
            var root = Environment.GetEnvironmentVariable("DOTNET_ROOT");
            var ten = OperatingSystem.IsWindows() ? "dotnet.exe" : "dotnet";
            if (!string.IsNullOrEmpty(root) && File.Exists(Path.Combine(root, ten))) return Path.Combine(root, ten);
            if (OperatingSystem.IsWindows())
            {
                var pf = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "dotnet", ten);
                if (File.Exists(pf)) return pf;
            }
            return ten;
        }

        private int TimCong(params int?[] tranh)
        {
            var bo = new HashSet<int>(tranh.Where(x => x.HasValue).Select(x => x!.Value));
            if (TT.BE != null) bo.Add(TT.BE.Cong);
            if (TT.FE != null) bo.Add(TT.FE.Cong);
            for (int c = _cfg.CongBatDau; c < _cfg.CongBatDau + 400; c++)
            {
                if (bo.Contains(c)) continue;
                try { var l = new TcpListener(IPAddress.Loopback, c); l.Start(); l.Stop(); return c; } catch (SocketException) { }
            }
            throw new InvalidOperationException($"Không còn cổng trống từ {_cfg.CongBatDau}.");
        }

        private static readonly string[] _boBienIis = { "ASPNETCORE_PORT", "ASPNETCORE_TOKEN", "ASPNETCORE_URLS", "ASPNETCORE_APPL_PATH", "ASPNETCORE_HTTPS_PORT", "ASPNETCORE_HTTPS_PORTS", "ASPNETCORE_HTTP_PORTS", "ASPNETCORE_HOSTINGSTARTUPASSEMBLIES", "SB_CONG_DIEU_PHOI" };

        /// <summary>Khởi chạy tiến trình con ở cổng dự phòng và chờ /health đạt (tối đa ChoHealthGiay). Lỗi → tự tắt tiến trình vừa chạy rồi ném lỗi.</summary>
        public async Task<TienTrinhCon> ChayAsync(string tp, string thuMucTp, Action<string> ghi, CancellationToken huy, int? tranhCong = null)
        {
            var dll = Path.Combine(thuMucTp, tp + ".dll");
            if (!File.Exists(dll)) throw new FileNotFoundException($"Không có {tp}.dll trong {thuMucTp}");
            var cong = TimCong(tranhCong);
            var exe = Path.Combine(thuMucTp, tp + ".exe");
            var psi = OperatingSystem.IsWindows() && File.Exists(exe) ? new ProcessStartInfo(exe) : new ProcessStartInfo(TimDotnet());
            if (psi.FileName != exe) psi.ArgumentList.Add(dll);
            psi.ArgumentList.Add("--urls"); psi.ArgumentList.Add($"http://127.0.0.1:{cong}");
            psi.ArgumentList.Add("--contentRoot"); psi.ArgumentList.Add(thuMucTp);
            psi.WorkingDirectory = thuMucTp;
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            foreach (var k in psi.Environment.Keys.ToList())
                if (_boBienIis.Contains(k, StringComparer.OrdinalIgnoreCase) || k.StartsWith("ASPNETCORE_IIS", StringComparison.OrdinalIgnoreCase) || k.StartsWith("ASPNETCORE_ANCM", StringComparison.OrdinalIgnoreCase))
                    psi.Environment.Remove(k);
            var phienBan = GoiCapNhat.DocPhienBanThanhPhan(thuMucTp) ?? "?";
            psi.Environment["SB_TIEN_TRINH_CON"] = "1";
            psi.Environment["SB_THANH_PHAN"] = tp;
            psi.Environment["SB_PHIEN_BAN"] = phienBan;
            psi.Environment["SB_TOKEN_DIEU_PHOI"] = TT.Token;
            psi.Environment["SB_KHOA_BAO_VE"] = _cfg.ThuMucKhoa;
            if (tp == "FE" && !string.IsNullOrWhiteSpace(_cfg.BEUrlChoFE)) psi.Environment["BEUrl"] = _cfg.BEUrlChoFE;

            ghi($"  · khởi chạy {tp} {phienBan} tại 127.0.0.1:{cong} ({Path.GetFileName(psi.FileName)})");
            var p = Process.Start(psi) ?? throw new InvalidOperationException("Không khởi chạy được tiến trình " + tp);
            var t = new TienTrinhCon { ThanhPhan = tp, Pid = p.Id, Cong = cong, ThuMuc = thuMucTp, PhienBan = phienBan, BatDau = DateTime.Now, P = p };
            var han = DateTime.UtcNow.AddSeconds(_cfg.ChoHealthGiay);
            string? loiCuoi = null;
            try
            {
                while (DateTime.UtcNow < han)
                {
                    huy.ThrowIfCancellationRequested();
                    if (p.HasExited) throw new InvalidOperationException($"{tp} tự thoát lúc khởi động (mã {p.ExitCode}). Xem nhật ký log4net / Event Viewer của bản mới.");
                    var (ok, chiTiet) = await HealthAsync(cong, huy);
                    if (ok) { ghi($"  · {tp} /health đạt sau {(DateTime.UtcNow - han.AddSeconds(-_cfg.ChoHealthGiay)).TotalSeconds:N0} giây (pid {p.Id})"); return t; }
                    if (chiTiet != null && chiTiet != loiCuoi) { loiCuoi = chiTiet; ghi($"  · {tp} chưa đạt: {chiTiet}"); }
                    await Task.Delay(1000, huy);
                }
                throw new TimeoutException($"{tp} không đạt /health sau {_cfg.ChoHealthGiay} giây{(loiCuoi == null ? "" : " — " + loiCuoi)}.");
            }
            catch
            {
                Giet(t, ghi);
                throw;
            }
        }

        /// <summary>GET /health của tiến trình con. (đạt, chi tiết lỗi)</summary>
        public async Task<(bool Ok, string? ChiTiet)> HealthAsync(int cong, CancellationToken huy = default)
        {
            try
            {
                using var kq = await _http.GetAsync($"http://127.0.0.1:{cong}/health", huy);
                var noi = await kq.Content.ReadAsStringAsync(huy);
                if (kq.StatusCode == HttpStatusCode.OK) return (true, null);
                try { var j = JsonNode.Parse(noi); return (false, $"HTTP {(int)kq.StatusCode} — {j?["loi"] ?? j?["sql"] ?? noi}"); } catch { return (false, $"HTTP {(int)kq.StatusCode}"); }
            }
            catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException) { return (false, null); }
        }

        public async Task<JsonNode?> HealthChiTietAsync(TienTrinhCon? t)
        {
            if (t == null) return null;
            try { using var kq = await _http.GetAsync($"http://127.0.0.1:{t.Cong}/health"); return JsonNode.Parse(await kq.Content.ReadAsStringAsync()); }
            catch (Exception ex) { return new JsonObject { ["trangThai"] = "loi", ["loi"] = ex.Message }; }
        }

        /// <summary>Gọi thử một trang để nạp sẵn (Razor, kết nối) — người dùng đầu tiên sau khi chuyển luồng không phải chờ</summary>
        public async Task LamNongAsync(TienTrinhCon t, string duong)
        {
            try { using var r = new HttpRequestMessage(HttpMethod.Get, t.DiaChi.TrimEnd('/') + duong); using var _ = await _http.SendAsync(r); } catch { }
        }

        public bool ConSong(TienTrinhCon? t)
        {
            if (t == null) return false;
            try
            {
                t.P ??= Process.GetProcessById(t.Pid);
                return !t.P.HasExited;
            }
            catch { return false; }
        }

        /// <summary>Tắt êm: chờ xả lệnh đang chạy (XaLuongGiay) → /__sb/tat (StopApplication, ASP.NET chờ lệnh dở tối đa TatEmGiay) → quá hạn mới Kill.</summary>
        public async Task TatEmAsync(TienTrinhCon? t, Action<string> ghi, bool choXa = true)
        {
            if (t == null) return;
            if (choXa && _cfg.XaLuongGiay > 0) { ghi($"  · chờ {_cfg.XaLuongGiay} giây cho lệnh đang chạy ở {t.ThanhPhan} cũ (cổng {t.Cong}) xong"); await Task.Delay(TimeSpan.FromSeconds(_cfg.XaLuongGiay)); }
            if (!ConSong(t)) { ghi($"  · {t.ThanhPhan} cũ (pid {t.Pid}) đã dừng"); return; }
            try
            {
                using var r = new HttpRequestMessage(HttpMethod.Post, t.DiaChi + "__sb/tat");
                r.Headers.TryAddWithoutValidation("X-SB-Token", TT.Token);
                using var kq = await _http.SendAsync(r);
                ghi($"  · gửi lệnh tắt êm tới {t.ThanhPhan} cũ (pid {t.Pid}): HTTP {(int)kq.StatusCode}");
            }
            catch (Exception ex) { ghi("  · không gửi được lệnh tắt êm: " + ex.Message); }
            var han = DateTime.UtcNow.AddSeconds(_cfg.TatEmGiay + 5);
            while (DateTime.UtcNow < han && ConSong(t)) await Task.Delay(500);
            if (ConSong(t)) { ghi($"  · {t.ThanhPhan} cũ chưa dừng sau {_cfg.TatEmGiay + 5} giây → buộc dừng"); Giet(t, ghi); }
            else ghi($"  · {t.ThanhPhan} cũ (pid {t.Pid}) đã dừng êm");
        }

        public void Giet(TienTrinhCon? t, Action<string>? ghi)
        {
            if (t == null) return;
            try { if (ConSong(t)) { t.P!.Kill(true); t.P.WaitForExit(10000); ghi?.Invoke($"  · đã dừng {t.ThanhPhan} pid {t.Pid}"); } }
            catch (Exception ex) { ghi?.Invoke($"  · không dừng được pid {t.Pid}: {ex.Message}"); }
        }

        /// <summary>Cổng khởi động: nhận lại tiến trình con còn sống (đúng pid, /health đạt) — trả thành phần cần chạy lại</summary>
        public async Task<List<string>> NhanLaiAsync(Action<string> ghi)
        {
            var thieu = new List<string>();
            foreach (var tp in GoiCapNhat.THANH_PHAN)
            {
                var t = tp == "BE" ? TT.BE : TT.FE;
                if (t != null && ConSong(t) && (await HealthAsync(t.Cong)).Ok)
                {
                    var hc = await HealthChiTietAsync(t);
                    if (hc?["pid"]?.GetValue<int>() == t.Pid) { ghi($"Nhận lại {tp} đang chạy: pid {t.Pid}, cổng {t.Cong}, {t.PhienBan}"); continue; }
                }
                thieu.Add(tp);
            }
            return thieu;
        }
    }
}
