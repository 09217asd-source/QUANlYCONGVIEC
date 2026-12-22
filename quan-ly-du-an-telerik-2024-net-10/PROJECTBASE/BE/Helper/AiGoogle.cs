using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace BE.Helper
{
    /// <summary>
    /// 14/12/2026 — TẦNG DỰ PHÒNG GOOGLE GEMINI (chủ dự án: «khi hết token thì chuyển sang dùng Google (nhưng theo cơ chế bảo mật) rồi đến bình thường»).
    /// Thứ tự: Claude → Google Gemini → hàm sẵn có (quy tắc SQL / bản số liệu). Chỉ dùng cho job nền «cảnh báo khai trùng» + «tóm tắt tuần».
    /// BẢO MẬT:
    ///  - Khoá: nhập ở Cấu hình chung › «Claude hỗ trợ công việc» (mã hoá AES-GCM ở BE, CSDL chỉ giữ bản mã + 4 ký tự cuối, HT_AI_KHOA Id 2)
    ///    hoặc biến môi trường `SB_GEMINI_KEY`; không trả về trình duyệt, không ghi nhật ký.
    ///    Dùng khoá của dự án Google Cloud CÓ BẬT THANH TOÁN (gói trả phí: Google không dùng dữ liệu để huấn luyện; gói miễn phí thì có).
    ///  - Dữ liệu gửi đi không có họ tên (người = mã N1, N2…, cặp = số thứ tự); trước khi gửi còn che số điện thoại, email, số CCCD / tài khoản (dãy ≥ 9 số).
    ///  - Trần token tháng riêng: HT_CAUHINH_CHUNG 'AI_CONGVIEC'.TranTokenGoogle (mặc định 3.000.000), tắt bằng GoogleBat = false.
    ///  - Google báo hết hạn mức / khoá sai / quá tải → tạm ngưng (6 giờ / 10 phút) → xuống hàm sẵn có.
    ///  - Mô hình: biến môi trường `SB_GEMINI_MODEL` (mặc định gemini-2.5-flash).
    /// Token ghi AI_CV_LO Loai 'GOOGLE' (không tính vào trần Claude).
    /// </summary>
    public static class AiGoogle
    {
        private static readonly HttpClient _http = new() { Timeout = TimeSpan.FromSeconds(90) };
        private static readonly object _k = new();
        private static DateTime _ngungDen = DateTime.MinValue; private static string? _ngungLyDo;

        /// <summary>14/12: khoá nhập ở Cấu hình chung (HT_AI_KHOA Id 2, mã hoá) → biến môi trường SB_GEMINI_KEY. Tắt «Cho dùng» → null. AiKhoa.Lay nạp mỗi 5 phút.</summary>
        public static string? KhoaDb { get; set; }
        public static bool BatDb { get; set; } = true;
        public static string? Khoa => !BatDb ? null : KhoaDb is { Length: > 10 } d ? d : Environment.GetEnvironmentVariable("SB_GEMINI_KEY") is { Length: > 10 } k ? k : null;
        /// <summary>Mô hình: ô «Mô hình Google» ở Cấu hình chung (AI_CONGVIEC.MoHinhGoogle) → biến môi trường SB_GEMINI_MODEL → gemini-2.5-flash.</summary>
        public static string? MoHinhCauHinh { get; set; }
        public static string MoHinh => MoHinhCauHinh is { Length: > 0 } c && System.Text.RegularExpressions.Regex.IsMatch(c, @"^[\w.\-]{3,60}$") ? c
            : Environment.GetEnvironmentVariable("SB_GEMINI_MODEL") is { Length: > 0 } m ? m : "gemini-2.5-flash";
        public static void BoNgung() { lock (_k) { _ngungDen = DateTime.MinValue; _ngungLyDo = null; } }
        public static string? DangNgung { get { lock (_k) return _ngungDen > DateTime.UtcNow ? _ngungLyDo : null; } }

        /// <summary>Có dùng được không: có khoá, không tạm ngưng, chưa chạm trần riêng (dung/tran đọc từ AI_CV_LO Loai GOOGLE).</summary>
        public static bool SanSang(long dungThang, long tranThang) => Khoa != null && DangNgung == null && (tranThang <= 0 || dungThang < tranThang);

        /// <summary>Che thông tin cá nhân còn sót trong mô tả công việc trước khi gửi ra ngoài.</summary>
        public static string Che(string s)
        {
            if (string.IsNullOrEmpty(s)) return s;
            s = Regex.Replace(s, @"[\w.+-]+@[\w-]+(\.[\w-]+)+", "[email]");
            s = Regex.Replace(s, @"(?<!\d)(\+?84|0)(\d[\s.-]?){8,10}(?!\d)", "[sđt]");
            s = Regex.Replace(s, @"(?<!\d)\d{9,}(?!\d)", "[số]");
            return s;
        }

        /// <summary>Xét mã lỗi HTTP: hết hạn mức / khoá sai → tạm ngưng. Trả lý do ngắn (không kèm thân trả về). Dùng chung Hoi + AiCongCu (trợ lý).</summary>
        public static string XetLoiHttp(int ma, string txt)
        {
            bool loiKhoa = ma is 401 or 403 || (ma == 400 && txt.Contains("API key", StringComparison.OrdinalIgnoreCase));
            var lyDo = ma == 429 ? "Google hết hạn mức / quá tải" : loiKhoa ? "Khoá Google không hợp lệ hoặc chưa bật quyền" : $"Google lỗi {ma}";
            if (ma == 429 || loiKhoa)
                lock (_k) { _ngungDen = DateTime.UtcNow + (ma == 429 ? TimeSpan.FromMinutes(30) : TimeSpan.FromHours(6)); _ngungLyDo = lyDo; }
            return lyDo;
        }

        /// <summary>Gọi Gemini trả JSON. null = lỗi (đã tạm ngưng nếu là lỗi hạn mức / khoá).</summary>
        public static async Task<(string? text, long vao, long ra, string? loi)> Hoi(string heThong, string noiDung, int toiDaToken, CancellationToken stop)
        {
            var khoa = Khoa; if (khoa == null) return (null, 0, 0, "Chưa có khoá Google");
            var body = new
            {
                systemInstruction = new { parts = new[] { new { text = heThong } } },
                contents = new[] { new { role = "user", parts = new[] { new { text = Che(noiDung) } } } },
                generationConfig = new { responseMimeType = "application/json", maxOutputTokens = toiDaToken, temperature = 0.1 },
            };
            using var rq = new HttpRequestMessage(HttpMethod.Post, $"https://generativelanguage.googleapis.com/v1beta/models/{Uri.EscapeDataString(MoHinh)}:generateContent")
            { Content = JsonContent.Create(body) };
            rq.Headers.Add("x-goog-api-key", khoa);   // khoá ở header, không nằm trong URL (không lộ qua nhật ký proxy)
            try
            {
                using var rs = await _http.SendAsync(rq, stop);
                var txt = await rs.Content.ReadAsStringAsync(stop);
                if (!rs.IsSuccessStatusCode)
                {
                    return (null, 0, 0, XetLoiHttp((int)rs.StatusCode, txt));
                }
                var r = JsonDocument.Parse(txt).RootElement;
                long vao = 0, ra = 0;
                if (r.TryGetProperty("usageMetadata", out var u))
                {
                    if (u.TryGetProperty("promptTokenCount", out var a)) vao = a.GetInt64();
                    if (u.TryGetProperty("candidatesTokenCount", out var b)) ra = b.GetInt64();
                    if (u.TryGetProperty("thoughtsTokenCount", out var c)) ra += c.GetInt64();
                }
                var sb = new StringBuilder();
                if (r.TryGetProperty("candidates", out var cs) && cs.GetArrayLength() > 0 && cs[0].TryGetProperty("content", out var ct) && ct.TryGetProperty("parts", out var ps))
                    foreach (var p in ps.EnumerateArray()) if (p.TryGetProperty("text", out var t)) sb.Append(t.GetString());
                var s = sb.ToString(); int i = s.IndexOf('{'), j = s.LastIndexOf('}');
                return (i >= 0 && j > i ? s[i..(j + 1)] : null, vao, ra, i >= 0 ? null : "Google không trả JSON");
            }
            catch (Exception ex) when (ex is not OperationCanceledException || !stop.IsCancellationRequested)
            {
                return (null, 0, 0, "Không kết nối được Google: " + (ex.Message.Length > 120 ? ex.Message[..120] : ex.Message));
            }
        }

        public static decimal ChiPhi(long vao, long ra) => (vao * 0.30m + ra * 2.50m) / 1_000_000m;   // gemini-2.5-flash tham khảo, USD
    }
}
