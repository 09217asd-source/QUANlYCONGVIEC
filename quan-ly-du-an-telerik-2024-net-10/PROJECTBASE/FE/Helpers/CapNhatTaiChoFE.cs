using MODELS.COMMON;
using System.IO.Compression;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace FE.Helpers
{
    /// <summary>
    /// 11/12/2026 + 12/12/2026 — CÀI TẠI CHỖ phần FE: lõi dùng chung cho
    ///   (a) trang quản trị «Cập nhật &amp; Phục hồi» đang mở (CauHinhHeThongController.CapNhatFE — phiên admin), và
    ///   (b) TÁC TỬ FE (CapNhatTacTuFE dưới đây — phương án B + C, chủ dự án 12/12): FE tự hỏi BE mỗi 3 giây bằng khoá tác tử,
    ///       có lệnh thì tự làm — không cần ai mở trình duyệt. Khoá tác tử lấy MỘT LẦN khi admin bấm «Kết nối tác tử FE»,
    ///       lưu App_Data/CapNhatTaiCho/tactu.key (không nằm trong wwwroot, gói cài không ghi đè App_Data).
    /// Lệnh: ap-dung (tải tệp FE của gói → sao lưu + chép đè) / sua / hoan-tac. Mỗi mã lệnh chỉ làm một lần (hai đường cùng nhận không làm hai lần).
    /// Trước khi FE tự khởi động lại: ghi App_Data/CapNhatTaiCho/dau-fe.json (bản sao lưu) cho trình canh máy chủ — FE lên lại thì tự xoá.
    /// </summary>
    public static class CapNhatTaiChoFE
    {
        private static readonly SemaphoreSlim _mot = new(1, 1);
        private static readonly HashSet<string> _daLam = new();

        public static string ThuMuc(string goc) => Path.Combine(goc, "App_Data", "CapNhatTaiCho");
        public static string TepDau(string goc) => Path.Combine(ThuMuc(goc), "dau-fe.json");

        public static bool LaBaoVeFE(string rel) =>
            TaiChoTep.LaBaoVeMacDinh(rel) || rel.StartsWith("Logs/", StringComparison.OrdinalIgnoreCase) || rel.StartsWith("App_Data/", StringComparison.OrdinalIgnoreCase)
            || new[] { "wwwroot/uploads/", "wwwroot/viewer-cache/", "wwwroot/viewer-temp/", "wwwroot/TempViewer/" }.Any(p => rel.StartsWith(p, StringComparison.OrdinalIgnoreCase));

        public sealed record KetQua(bool DaLam, bool Ok, string? Loi, string? ChiTiet, bool KhoiDongLai, List<string> Log);

        /// <summary>Thực hiện một lệnh FE. taoClient: HttpClient BaseAddress = BEUrl (…/api/) đã gắn xác thực;
        /// urlGoi(id, ma) / urlXong: đường dẫn tải tệp FE + báo kết quả (khác nhau giữa phiên admin và khoá tác tử).</summary>
        public static async Task<KetQua> ThucHienAsync(string goc, string ma, string lenh, int id, List<int>? ids,
            Func<HttpClient> taoClient, Func<int, string, string> urlGoi, string urlXong, IHostApplicationLifetime vongDoi, CancellationToken huy)
        {
            if (string.IsNullOrWhiteSpace(ma) || lenh is not ("ap-dung" or "sua" or "hoan-tac")) throw new ArgumentException("Lệnh không hợp lệ.");
            if (!await _mot.WaitAsync(0, huy)) return new KetQua(false, false, "FE đang thực hiện lệnh khác.", null, false, new());
            var thuMuc = ThuMuc(goc);
            var tam = Path.Combine(thuMuc, "Temp", Regex.Replace(ma, "[^A-Za-z0-9-]", ""));
            var log = new List<string>();
            bool ok = true, coDll = false; string? loi = null, chiTiet = null, saoLuu = null;
            try
            {
                lock (_daLam) { if (!_daLam.Add(ma)) return new KetQua(true, true, null, "Lệnh này FE đã làm.", false, log); }
                try
                {
                    if (lenh is "ap-dung" or "sua")
                    {
                        using var c = taoClient();
                        using var r = await c.GetAsync(urlGoi(id, ma), HttpCompletionOption.ResponseHeadersRead, huy);
                        if (!r.IsSuccessStatusCode) throw new InvalidOperationException("Không tải được tệp FE từ BE (HTTP " + (int)r.StatusCode + "): " + await r.Content.ReadAsStringAsync(huy));
                        if (Directory.Exists(tam)) Directory.Delete(tam, true);
                        Directory.CreateDirectory(tam);
                        var zip = tam + ".zip";
                        await using (var ra = File.Create(zip)) await r.Content.CopyToAsync(ra, huy);
                        ZipFile.ExtractToDirectory(zip, tam, true);   // .NET chặn mục ra ngoài thư mục đích
                        File.Delete(zip);
                        if (lenh == "ap-dung")
                        {
                            saoLuu = Path.Combine(thuMuc, "Backups", id.ToString());
                            if (Directory.Exists(saoLuu)) Directory.Delete(saoLuu, true);
                        }
                        var kq = TaiChoTep.ApDung(goc, tam, saoLuu, LaBaoVeFE, log.Add);
                        coDll = kq.CoDll;
                        chiTiet = lenh == "sua"
                            ? (kq.SoGhi + kq.SoMoi == 0 ? "mọi tệp FE khớp mã băm" : $"đã chép lại {kq.SoGhi + kq.SoMoi} tệp FE")
                            : $"FE: ghi đè {kq.SoGhi}, thêm {kq.SoMoi}, giống hệt {kq.SoGiongBoQua}, giữ cấu hình {kq.SoBaoVeBoQua}";
                    }
                    else
                    {
                        int so = 0;
                        foreach (var x in ids ?? new() { id })
                        {
                            var bk = Path.Combine(thuMuc, "Backups", x.ToString());
                            if (!Directory.Exists(bk)) { log.Add($"  · bản #{x}: FE không có sao lưu — bỏ qua"); continue; }
                            var r = TaiChoTep.HoanTac(goc, bk, log.Add);
                            coDll |= r.CoDll; so++;
                        }
                        chiTiet = $"FE: hoàn tác {so} lần cài";
                    }
                }
                catch (Exception ex)
                {
                    ok = false; loi = ex.Message;
                    if (saoLuu != null && Directory.Exists(saoLuu)) try { TaiChoTep.HoanTac(goc, saoLuu, log.Add); log.Add("  · đã trả lại tệp FE như trước"); } catch (Exception e2) { log.Add("  · trả lại tệp FE lỗi: " + e2.Message); }
                }
                bool khoiDong = coDll && TaiChoTep.ChayTrongIIS;
                if (coDll && !khoiDong) chiTiet += " · FE không chạy trong IIS — cần khởi động lại FE thủ công";
                // dấu cho trình canh máy chủ: FE không lên lại được thì trả bản sao lưu này
                if (khoiDong && ok && saoLuu != null)
                    try { File.WriteAllText(TepDau(goc), JsonSerializer.Serialize(new { Ma = ma, Id = id, SaoLuuFE = saoLuu, GhiLuc = DateTime.Now })); } catch { }
                try
                {
                    using var c = taoClient();
                    var body = JsonSerializer.Serialize(new { Ma = ma, Ok = ok, Loi = loi, ChiTiet = chiTiet, KhoiDongLai = khoiDong });
                    using var r = await c.PostAsync(urlXong, new StringContent(body, Encoding.UTF8, "application/json"), huy);
                }
                catch (Exception ex) { log.Add("  · báo BE lỗi: " + ex.Message); }
                if (khoiDong) _ = Task.Run(async () => { await Task.Delay(2500); vongDoi.StopApplication(); });
                return new KetQua(false, ok, loi, chiTiet, khoiDong, log);
            }
            finally
            {
                try { if (Directory.Exists(tam)) Directory.Delete(tam, true); } catch { }
                _mot.Release();
            }
        }

        /// <summary>Danh sách tệp FE đang chạy + SHA-256 (trừ cấu hình / dữ liệu tải lên / App_Data / Logs) — máy build chỉ gói tệp khác.</summary>
        public static Dictionary<string, string> LietKeTep(string goc)
        {
            var kq = new SortedDictionary<string, string>(StringComparer.Ordinal);
            foreach (var f in Directory.EnumerateFiles(goc, "*", SearchOption.AllDirectories))
            {
                var rel = Path.GetRelativePath(goc, f).Replace('\\', '/');
                if (rel.Contains(TaiChoTep.DUOI_CU) || LaBaoVeFE(rel)) continue;
                try { kq[rel] = TaiChoTep.Sha(f); } catch { }
            }
            return new Dictionary<string, string>(kq, StringComparer.Ordinal);
        }
    }

    /// <summary>12/12/2026 — TÁC TỬ FE (dịch vụ nền): có khoá tác tử thì mỗi 3 giây báo BE «còn sống» và nhận lệnh cài FE.</summary>
    public sealed class CapNhatTacTuFE : BackgroundService
    {
        public const string TEN_TEP_KHOA = "tactu.key";
        private readonly IWebHostEnvironment _env;
        private readonly IHostApplicationLifetime _vd;
        private readonly ILogger<CapNhatTacTuFE> _log;
        private DateTime _guiTepLuc = DateTime.MinValue;

        public CapNhatTacTuFE(IWebHostEnvironment env, IHostApplicationLifetime vd, ILogger<CapNhatTacTuFE> log) { _env = env; _vd = vd; _log = log; }

        public static string TepKhoa(string goc) => Path.Combine(CapNhatTaiChoFE.ThuMuc(goc), TEN_TEP_KHOA);

        public static void LuuKhoa(string goc, string khoa)
        {
            Directory.CreateDirectory(CapNhatTaiChoFE.ThuMuc(goc));
            File.WriteAllText(TepKhoa(goc), khoa.Trim());
        }

        private string? DocKhoa() { try { var p = TepKhoa(_env.ContentRootPath); return File.Exists(p) ? File.ReadAllText(p).Trim() : null; } catch { return null; } }

        private static HttpClient Client(string khoa)
        {
            var c = Common.TaoClient();
            c.Timeout = TimeSpan.FromMinutes(10);
            c.BaseAddress = new Uri(Common.CauHinh("BEUrl"));
            c.DefaultRequestHeaders.TryAddWithoutValidation("X-SB-Khoa", khoa);
            return c;
        }

        protected override async Task ExecuteAsync(CancellationToken huy)
        {
            var goc = _env.ContentRootPath;
            // FE đã lên lại sau khi cài → xoá dấu cho trình canh
            try { await Task.Delay(TimeSpan.FromSeconds(5), huy); var d = CapNhatTaiChoFE.TepDau(goc); if (File.Exists(d)) File.Delete(d); } catch { }
            var chayTu = System.Diagnostics.Process.GetCurrentProcess().StartTime;
            int loiLienTiep = 0;
            while (!huy.IsCancellationRequested)
            {
                var khoa = DocKhoa();
                if (string.IsNullOrEmpty(khoa) || string.IsNullOrWhiteSpace(Common.CauHinh("BEUrl"))) { await Ngu(30, huy); continue; }
                try
                {
                    using var c = Client(khoa);
                    var nhip = JsonSerializer.Serialize(new { PhienBan = HeThongDiemCuoi.PhienBan(goc), Pid = Environment.ProcessId, ChayTu = chayTu, May = Environment.MachineName });
                    using var r = await c.PostAsync("system/deploy/fe/nhip", new StringContent(nhip, Encoding.UTF8, "application/json"), huy);
                    if (r.StatusCode == System.Net.HttpStatusCode.Unauthorized) { _log.LogWarning("Khoá tác tử FE bị từ chối (đã thu hồi?)"); await Ngu(120, huy); continue; }
                    if (r.StatusCode == System.Net.HttpStatusCode.NotFound) { await Ngu(300, huy); continue; }   // BE cũ chưa có API triển khai
                    var s = await r.Content.ReadAsStringAsync(huy);
                    loiLienTiep = 0;
                    using var doc = JsonDocument.Parse(s);
                    if (doc.RootElement.TryGetProperty("Data", out var d) && d.ValueKind == JsonValueKind.Object && d.TryGetProperty("Lenh", out var l) && l.ValueKind == JsonValueKind.Object)
                    {
                        var ma = l.GetProperty("Ma").GetString() ?? "";
                        var lenh = l.GetProperty("Lenh").GetString() ?? "";
                        var id = l.GetProperty("Id").GetInt32();
                        var ids = l.TryGetProperty("Ids", out var a) && a.ValueKind == JsonValueKind.Array ? a.EnumerateArray().Select(x => x.GetInt32()).ToList() : null;
                        _log.LogInformation("Tác tử FE nhận lệnh {Lenh} #{Id}", lenh, id);
                        await CapNhatTaiChoFE.ThucHienAsync(goc, ma, lenh, id, ids, () => Client(khoa),
                            (i, m) => $"system/deploy/fe/{i}/goi?ma={Uri.EscapeDataString(m)}", "system/deploy/fe/xong", _vd, huy);
                        _guiTepLuc = DateTime.MinValue;   // gửi lại danh sách tệp sau khi cài
                        continue;
                    }
                    if ((DateTime.Now - _guiTepLuc).TotalHours >= 6) { _guiTepLuc = DateTime.Now; _ = Task.Run(() => GuiTepAsync(khoa, goc, huy), huy); }
                }
                catch (OperationCanceledException) when (huy.IsCancellationRequested) { return; }
                catch (Exception ex) { if (++loiLienTiep % 20 == 1) _log.LogWarning(ex, "Tác tử FE không gọi được BE"); }
                await Ngu(loiLienTiep > 5 ? 15 : 3, huy);
            }
        }

        private async Task GuiTepAsync(string khoa, string goc, CancellationToken huy)
        {
            try
            {
                var tep = await Task.Run(() => CapNhatTaiChoFE.LietKeTep(goc), huy);
                using var c = Client(khoa);
                var body = JsonSerializer.Serialize(new { PhienBan = HeThongDiemCuoi.PhienBan(goc), Tep = tep });
                using var r = await c.PostAsync("system/deploy/fe/tep", new StringContent(body, Encoding.UTF8, "application/json"), huy);
            }
            catch (Exception ex) { _log.LogWarning(ex, "Tác tử FE gửi danh sách tệp lỗi"); _guiTepLuc = DateTime.MinValue; }
        }

        private static async Task Ngu(int giay, CancellationToken huy) { try { await Task.Delay(TimeSpan.FromSeconds(giay), huy); } catch { } }
    }
}
