using DATABASECONNECT.Infrastructure;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using REPONSITORY.HETHONG;
using System.Data;
using System.Diagnostics;
using System.Globalization;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace BE.Helper
{
    /// <summary>
    /// 16/12/2026 — ĐỒNG BỘ SẢN LƯỢNG TỪ HỆ THỐNG SỐ HOÁ KHÁC (kiểu «get-san-luong»). Hệ thống kia chỉ có hỏi – đáp nên BE tự hỏi theo nhịp:
    ///  · mỗi NhipGiay (mặc định 30 giây) hỏi SoNgay gần nhất; mỗi 15 phút hỏi lại 31 ngày (nhận số sửa muộn); lần đầu / mỗi ngày một lần / bấm «Đồng bộ ngay» hỏi từ TuNgay.
    ///  · nội dung giống lần trước thì không đụng CSDL (chỉ ghi giờ gọi). Lỗi thì giãn nhịp 30 giây → 10 phút, hết lỗi tự đọc lại đủ khoảng ngày → không mất số.
    ///  · một máy chạy một lúc (KhoaJob). Không ai bật kết nối nào thì không gọi ra ngoài. Tắt trên một máy: "LienThongSanLuong:Bat": "false".
    ///  · khoá truy cập: chỉ lưu bản AES-GCM (AiKhoa.MaHoa), giải ở BE ngay trước khi gọi, không ghi nhật ký, không trả về trình duyệt, không đi theo chuyển hướng.
    /// SQL: DOCUMENTS/ChamCong/LienThongSanLuong/lienthong_sanluong_16-12.sql
    /// </summary>
    public class SanLuongLienThongScheduler : BackgroundService
    {
        private const int TOI_DA_BYTE = 20 * 1024 * 1024;
        private static readonly HttpClient _http = new(new HttpClientHandler { AllowAutoRedirect = false, AutomaticDecompression = DecompressionMethods.All }) { Timeout = TimeSpan.FromSeconds(60), MaxResponseContentBufferSize = TOI_DA_BYTE };
        private readonly IServiceScopeFactory _scope; private readonly IConfiguration _config;
        private sealed class Nho { public DateTime Ke = DateTime.MinValue, Vua = DateTime.MinValue, Xet = DateTime.MinValue; public DateTime Du = DateTime.MinValue; public int Loi; public Dictionary<string, string> Bam = new(); public string Kieu = ""; }
        private readonly Dictionary<Guid, Nho> _nho = new();
        public SanLuongLienThongScheduler(IServiceScopeFactory scope, IConfiguration config) { _scope = scope; _config = config; }

        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            try { await Task.Delay(TimeSpan.FromSeconds(25), stop); } catch (OperationCanceledException) { return; }
            while (!stop.IsCancellationRequested)
            {
                var nghi = 5;
                if (!string.Equals(_config["LienThongSanLuong:Bat"], "false", StringComparison.OrdinalIgnoreCase))
                    try { using var sk = _scope.CreateScope(); KhoaJob.Chay(sk.ServiceProvider, "lienthong-sanluong", () => MotLuot(sk.ServiceProvider), chiGhiLoi: true); }
                    catch (Exception) { nghi = 60; }   // CSDL ngừng / chưa chạy SQL: giãn ra
                try { await Task.Delay(TimeSpan.FromSeconds(nghi), stop); } catch (OperationCanceledException) { return; }
            }
        }

        private void MotLuot(IServiceProvider sp)
        {
            var sb = sp.GetRequiredService<IEncryptDecrypt>().DecryptText(_config.GetConnectionString("DatabaseContext"));
            foreach (var n in Sp(sb, "dbo.sp_CL_SLLT_Job", ("@iLenh", "ds")))
            {
                var id = (Guid)n["Id"]!; if (!_nho.TryGetValue(id, out var h)) _nho[id] = h = new Nho();
                var yc = n["YeuCau"] as DateTime?;
                var kieu = $"{n["DiaChi"]}|{n["KhoaMa"]}|{n["TuNgay"]}|{n["CauTruc"]}"; if (kieu != h.Kieu) { _nho[id] = h = new Nho { Kieu = kieu }; }   // đổi cấu hình → đọc lại từ đầu
                if (yc == null && DateTime.Now < h.Ke) continue;
                Chay(sb, id, n, h, yc);
            }
        }

        private static void Chay(string sb, Guid id, Dictionary<string, object?> n, Nho h, DateTime? yc)
        {
            var nhip = Math.Clamp(Convert.ToInt32(n["NhipGiay"]), 15, 3600);
            try
            {
                var tuNgay = Convert.ToDateTime(n["TuNgay"]).Date; DateTime nay = DateTime.Today, tu;
                var du = yc != null || h.Du.Date != nay || h.Loi > 0; var vua = !du && DateTime.Now - h.Vua >= TimeSpan.FromMinutes(15);
                tu = du ? tuNgay : nay.AddDays(1 - (vua ? 31 : Convert.ToInt32(n["SoNgay"]))); if (tu < tuNgay) tu = tuNgay;
                var dh = Stopwatch.StartNew(); long ms = 0; var doi = false;
                for (var a = tu; a <= nay; a = a.AddDays(31))
                {
                    var b = a.AddDays(30) < nay ? a.AddDays(30) : nay;
                    dh.Restart(); var tho = Goi(n, a, b); ms = Math.Max(ms, dh.ElapsedMilliseconds);
                    var bam = Convert.ToHexString(SHA256.HashData(tho)); var kh = $"{a:yyyyMMdd}-{b:yyyyMMdd}";
                    if (yc == null && h.Bam.TryGetValue(kh, out var cu) && cu == bam) continue;
                    var json = ChuanHoa(tho, n["CauTruc"] as string, a, b);
                    // 16/12: đoạn ngày nguồn chưa có dòng nào → bỏ qua, giữ nguyên số đang có, KHÔNG coi là lỗi (trước: lỗi cả lượt, không tới được hôm nay + giãn nhịp tới 10 phút)
                    if (json == null) { h.Bam[kh] = bam; continue; }
                    var kq = Sp(sb, "dbo.sp_CL_SLLT_Nhan", ("@NguonId", id), ("@Tu", a), ("@Den", b), ("@Json", json)).FirstOrDefault();
                    // 17/12: nguồn có giờ làm → ghép theo CCCD, ghi Dữ liệu chấm công chỉnh lý (lienthong_giolam_17-12.sql); nguồn chưa trả giờ thì không gọi
                    if (json.Contains("\"B\":\"") || json.Contains("\"E\":\"")) Sp(sb, "dbo.sp_CL_SLLT_GioLam", ("@NguonId", id), ("@Tu", a), ("@Den", b), ("@Json", json));
                    doi |= Convert.ToInt32(kq?["SoDoi"] ?? 0) > 0; h.Bam[kh] = bam;
                }
                // có số đổi → ghi ngay; không đổi vẫn xét lại mỗi phút (người quản lý vừa phân công / sửa ô / mở khoá tháng)
                if (doi || du || DateTime.Now - h.Xet >= TimeSpan.FromMinutes(1)) { Sp(sb, "dbo.sp_CL_SLLT_Ghi", ("@NguonId", id)); h.Xet = DateTime.Now; }
                if (h.Bam.Count > 200) h.Bam.Clear();
                if (du) h.Du = nay; if (du || vua) h.Vua = DateTime.Now;
                h.Loi = 0; h.Ke = DateTime.Now.AddSeconds(nhip);
                Sp(sb, "dbo.sp_CL_SLLT_Job", ("@iLenh", "xong"), ("@iNguonId", id), ("@iMs", (int)ms), ("@iYeuCau", yc));
            }
            catch (Exception ex)
            {
                h.Loi++; h.Ke = DateTime.Now.AddSeconds(ex is LoiLienThong { Khoa: true } ? 600 : Math.Min(600, Math.Max(nhip, 30) * Math.Pow(2, Math.Min(h.Loi - 1, 5))));
                Sp(sb, "dbo.sp_CL_SLLT_Job", ("@iLenh", "loi"), ("@iNguonId", id), ("@iLoi", LoiGon(ex)), ("@iYeuCau", yc));
            }
        }

        private sealed class LoiLienThong : Exception { public bool Khoa; public LoiLienThong(string m, bool khoa = false) : base(m) { Khoa = khoa; } }

        /// <summary>Câu lỗi cho người quản lý: không kèm khoá, địa chỉ, nội dung trả về.</summary>
        private static string LoiGon(Exception ex) => ex switch
        {
            LoiLienThong l => l.Message,
            TaskCanceledException => "Hệ thống nguồn không trả lời trong 60 giây.",
            HttpRequestException => "Không kết nối được tới hệ thống nguồn.",
            SqlException s when s.Number is >= 52300 and < 52400 => s.Errors[0].Message,
            SqlException s => "Chưa lưu được vào SmartBee (mã " + s.Number + ").",
            JsonException => "Không đọc được dữ liệu trả về, có thể hệ thống nguồn đang bảo trì.",
            _ => "Không đọc được dữ liệu trả về (" + ex.GetType().Name + ")."
        };

        private static byte[] Goi(Dictionary<string, object?> n, DateTime tu, DateTime den)
        {
            if (!Uri.TryCreate(n["DiaChi"] as string, UriKind.Absolute, out var u) || u.Scheme != Uri.UriSchemeHttps) throw new LoiLienThong("Địa chỉ kết nối không hợp lệ.", true);
            var khoa = AiKhoa.GiaiMa(n["KhoaMa"] as string) ?? throw new LoiLienThong("Không giải được khoá truy cập, hãy nhập lại khoá.", true);
            using var rq = new HttpRequestMessage(HttpMethod.Post, u) { Content = new StringContent($"{{\"TuNgay\":\"{tu:yyyy-MM-dd}\",\"DenNgay\":\"{den:yyyy-MM-dd}\"}}", Encoding.UTF8, "application/json") };
            if (!rq.Headers.TryAddWithoutValidation("Authorization", "Bearer " + khoa)) throw new LoiLienThong("Khoá truy cập không đúng dạng.", true);
            using var rs = _http.Send(rq);
            if (rs.StatusCode is HttpStatusCode.Unauthorized or HttpStatusCode.Forbidden) throw new LoiLienThong("Hệ thống nguồn từ chối khoá truy cập (mã " + (int)rs.StatusCode + ").", true);
            if (!rs.IsSuccessStatusCode) throw new LoiLienThong("Hệ thống nguồn báo lỗi (mã " + (int)rs.StatusCode + ").");
            using var s = rs.Content.ReadAsStream(); using var m = new MemoryStream(); s.CopyTo(m); return m.ToArray();
        }

        /// <summary>Đưa về [{K,T,S,C,D,Tr,N,V}]. Mọi trường số ngoài trường định danh đều là một công đoạn → hệ thống khác có cột khác vẫn dùng được; tên trường khác thì khai ở CauTruc.</summary>
        public static string? ChuanHoa(byte[] tho, string? cauTruc, DateTime tu, DateTime den)
        {
            string Ten(JsonObject? c, string k, string md) => c?[k]?.ToString() is { Length: > 0 } x ? x : md;
            JsonObject? ct = null; try { ct = string.IsNullOrWhiteSpace(cauTruc) ? null : JsonNode.Parse(cauTruc) as JsonObject; } catch { }
            string fDs = Ten(ct, "DuLieu", "Result"), fTen = Ten(ct, "HoTen", "HoTen"), fCc = Ten(ct, "CCCD", "CCCD"), fNs = Ten(ct, "NgaySinh", "NgaySinh"), fNg = Ten(ct, "Ngay", "NgayLamViec"), fDt = Ten(ct, "DienThoai", "SoDienThoai"),
                   fBd = Ten(ct, "ThoiGianBatDau", "ThoiGianBatDau"), fKt = Ten(ct, "ThoiGianKetThuc", "ThoiGianKetThuc");   // 17/12: giờ làm → CHINHLY_DULIEUCHAMCONG.GioVao / GioRa (sp_CL_SLLT_GioLam)
            var boQua = (ct?["BoQua"] as JsonArray)?.Select(x => x?.ToString() ?? "").ToHashSet(StringComparer.OrdinalIgnoreCase) ?? new();
            using var doc = JsonDocument.Parse(tho); var goc = doc.RootElement;
            if (goc.ValueKind == JsonValueKind.Object && goc.TryGetProperty("Success", out var ok) && ok.ValueKind == JsonValueKind.False) throw new LoiLienThong("Hệ thống nguồn báo không thành công.");
            JsonElement ds = goc; if (goc.ValueKind == JsonValueKind.Object && !goc.TryGetProperty(fDs, out ds)) throw new LoiLienThong("Dữ liệu trả về không có danh sách sản lượng.");
            if (ds.ValueKind != JsonValueKind.Array) throw new LoiLienThong("Dữ liệu trả về không có danh sách sản lượng.");
            string? Chu(JsonElement d, string k) => d.TryGetProperty(k, out var v) && v.ValueKind is JsonValueKind.String or JsonValueKind.Number ? v.ToString().Trim() : null;
            DateTime? Ngay(string? s) => DateTime.TryParse(s, CultureInfo.InvariantCulture, DateTimeStyles.None, out var x) ? x.Date : null;
            (DateTime? B, DateTime? E) GioLam(JsonElement d, DateTime ng)   // nhận «HH:mm» hoặc ngày giờ đầy đủ; ngày mặc định 0001 và cặp 00:00 – 00:00 = nguồn chưa có giờ
            {
                (DateTime? Luc, bool ChiGio) Doc(string? s) => TimeOnly.TryParse(s, CultureInfo.InvariantCulture, DateTimeStyles.None, out var g) ? (ng.Add(g.ToTimeSpan()), true)
                    : DateTime.TryParse(s, CultureInfo.InvariantCulture, DateTimeStyles.None, out var x) && x.Year > 1900 ? (x, false) : (null, false);
                var (b, _) = Doc(Chu(d, fBd)); var (e, chiGio) = Doc(Chu(d, fKt));
                if ((b ?? ng).TimeOfDay == TimeSpan.Zero && (e ?? ng).TimeOfDay == TimeSpan.Zero) return (null, null);
                if (chiGio && e < b) e = e.Value.AddDays(1);   // ca qua đêm
                return (b, e);
            }
            var ra = new List<(string K, string T, DateTime? S, string? C, string? D, DateTime N, Dictionary<string, double> V, DateTime? B, DateTime? E)>(); var dem = new Dictionary<string, int>(); var la = 0;
            foreach (var d in ds.EnumerateArray())
            {
                if (d.ValueKind != JsonValueKind.Object) { la++; continue; }
                var ten = string.Join(' ', (Chu(d, fTen) ?? "").Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries)); var ngay = Ngay(Chu(d, fNg));
                if (ten.Length == 0 || ngay == null) { la++; continue; }
                if (ngay < tu || ngay > den) continue;
                var cc = new string((Chu(d, fCc) ?? "").Where(char.IsLetterOrDigit).ToArray()); if (cc.Length is 0 or > 20) cc = "";
                var sinh = Ngay(Chu(d, fNs)); if (sinh < new DateTime(1900, 1, 1)) sinh = null;
                var k = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes($"{ten.Normalize(NormalizationForm.FormC).ToLowerInvariant()}|{sinh:yyyyMMdd}|{cc}")))[..40];
                var dt = new string((Chu(d, fDt) ?? "").Where(char.IsAsciiDigit).ToArray()); if (dt.StartsWith("84") && dt.Length == 11) dt = "0" + dt[2..]; if (dt.Length is < 9 or > 15) dt = "";   // chỉ để gợi ý ghép, không nằm trong khoá (số có thể đổi)
                var v = new Dictionary<string, double>();
                foreach (var p in d.EnumerateObject())
                    if (p.Value.ValueKind == JsonValueKind.Number && p.Name != fTen && p.Name != fCc && p.Name != fNs && p.Name != fNg && p.Name != fDt && p.Name != fBd && p.Name != fKt && !boQua.Contains(p.Name) && p.Value.TryGetDouble(out var so) && double.IsFinite(so)) v[p.Name] = so;
                var (bd, kt) = GioLam(d, ngay.Value);
                ra.Add((k, ten.Length > 200 ? ten[..200] : ten, sinh, cc.Length == 0 ? null : cc, dt.Length == 0 ? null : dt, ngay.Value, v, bd, kt));
                var kd = k + ngay.Value.ToString("yyyyMMdd"); dem[kd] = dem.GetValueOrDefault(kd) + 1;
            }
            if (ra.Count == 0) { if (la > 0) throw new LoiLienThong("Cấu trúc dữ liệu trả về đã đổi, không đọc được họ tên / ngày."); return null; }   // rỗng: nơi gọi bỏ qua đoạn ngày này
            var trung = dem.Where(x => x.Value > 1).Select(x => x.Key[..40]).ToHashSet();   // hai dòng cùng tên, ngày sinh, CCCD trong một ngày: không biết là ai → không ghi
            return JsonSerializer.Serialize(ra.Select(x => new { x.K, x.T, S = x.S?.ToString("yyyy-MM-dd"), x.C, x.D, Tr = trung.Contains(x.K) ? 1 : 0, N = x.N.ToString("yyyy-MM-dd"), x.V, B = x.B?.ToString("yyyy-MM-ddTHH:mm:ss"), E = x.E?.ToString("yyyy-MM-ddTHH:mm:ss") }));
        }

        private static List<Dictionary<string, object?>> Sp(string chuoi, string ten, params (string, object?)[] p)
        {
            using var cn = KetNoiSql.Tao(chuoi); cn.Open();
            using var cmd = new SqlCommand(ten, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
            foreach (var (t, v) in p) if (v is string s) cmd.Parameters.Add(t, SqlDbType.NVarChar, -1).Value = s; else if (v is DateTime d) cmd.Parameters.Add(t, SqlDbType.DateTime2).Value = d; else cmd.Parameters.AddWithValue(t, v ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(); for (var i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
    }
}
