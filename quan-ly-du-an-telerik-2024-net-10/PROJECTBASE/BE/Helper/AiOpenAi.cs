using System.Net.Http.Json;
using System.Text.Json;

namespace BE.Helper
{
    /// <summary>
    /// 14/12/2026 — NHÀ CUNG CẤP CHATGPT (OpenAI) (chủ dự án: «tích hợp luôn ChatGPT»), cùng cơ chế bảo mật với Google (AiGoogle.cs):
    ///  - Khoá: nhập ở Cấu hình chung (mã hoá, HT_AI_KHOA Id 3) hoặc biến môi trường `SB_OPENAI_KEY`; không trả về trình duyệt; gửi ở header Authorization.
    ///  - API OpenAI mặc định không dùng dữ liệu để huấn luyện; gửi thêm "store": false (không lưu hội thoại phía OpenAI).
    ///  - Dữ liệu không họ tên (mã N1…, số cặp) + che SĐT / email / dãy ≥ 9 số (AiGoogle.Che).
    ///  - Trần token tháng riêng AI_CONGVIEC.TranTokenOpenAI (mặc định 3.000.000); token ghi AI_CV_LO Loai 'OPENAI'.
    ///  - Mô hình: AI_CONGVIEC.MoHinhOpenAI → biến môi trường SB_OPENAI_MODEL → gpt-4.1-mini.
    ///  - Hết hạn mức (insufficient_quota) / khoá sai → tạm ngưng 6 giờ; quá tải (429) → 30 phút.
    /// Thứ tự gọi chọn ở Cấu hình chung › «Claude hỗ trợ công việc» › Thứ tự gọi (AI_CONGVIEC.ThuTu).
    /// </summary>
    public static class AiOpenAi
    {
        private static readonly HttpClient _http = new() { Timeout = TimeSpan.FromSeconds(90) };
        private static readonly object _k = new();
        private static DateTime _ngungDen = DateTime.MinValue; private static string? _ngungLyDo;

        /// <summary>14/12: khoá nhập ở Cấu hình chung (HT_AI_KHOA Id 3, mã hoá) → biến môi trường SB_OPENAI_KEY. Tắt «Cho dùng» → null.</summary>
        public static string? KhoaDb { get; set; }
        public static bool BatDb { get; set; } = true;
        public static string? Khoa => !BatDb ? null : KhoaDb is { Length: > 10 } d ? d : Environment.GetEnvironmentVariable("SB_OPENAI_KEY") is { Length: > 10 } k ? k : null;
        public static string? MoHinhCauHinh { get; set; }
        public static string MoHinh => MoHinhCauHinh is { Length: > 0 } c && System.Text.RegularExpressions.Regex.IsMatch(c, @"^[\w.\-]{3,60}$") ? c
            : Environment.GetEnvironmentVariable("SB_OPENAI_MODEL") is { Length: > 0 } m ? m : "gpt-4.1-mini";
        public static void BoNgung() { lock (_k) { _ngungDen = DateTime.MinValue; _ngungLyDo = null; } }
        public static string? DangNgung { get { lock (_k) return _ngungDen > DateTime.UtcNow ? _ngungLyDo : null; } }

        /// <summary>Xét mã lỗi HTTP: hết tiền / khoá sai / quá tải → tạm ngưng. Trả lý do ngắn (không kèm thân trả về). Dùng chung Hoi + AiCongCu (trợ lý).</summary>
        public static string XetLoiHttp(int ma, string txt)
        {
            bool hetTien = txt.Contains("insufficient_quota", StringComparison.OrdinalIgnoreCase) || txt.Contains("billing", StringComparison.OrdinalIgnoreCase);
            var lyDo = hetTien ? "ChatGPT hết tiền nạp / hết hạn mức" : ma is 401 or 403 ? "Khoá ChatGPT không hợp lệ" : ma == 429 ? "ChatGPT quá tải" : $"ChatGPT lỗi {ma}";
            if (hetTien || ma is 401 or 403 or 429)
                lock (_k) { _ngungDen = DateTime.UtcNow + (ma == 429 && !hetTien ? TimeSpan.FromMinutes(30) : TimeSpan.FromHours(6)); _ngungLyDo = lyDo; }
            return lyDo;
        }

        public static async Task<(string? text, long vao, long ra, string? loi)> Hoi(string heThong, string noiDung, int toiDaToken, CancellationToken stop)
        {
            var khoa = Khoa; if (khoa == null) return (null, 0, 0, "Chưa có khoá ChatGPT");
            var body = new Dictionary<string, object>
            {
                ["model"] = MoHinh,
                ["messages"] = new object[] { new { role = "system", content = heThong + "\nChỉ trả về JSON." }, new { role = "user", content = AiGoogle.Che(noiDung) } },
                ["response_format"] = new { type = "json_object" },
                ["max_completion_tokens"] = toiDaToken,
                ["store"] = false,
            };
            using var rq = new HttpRequestMessage(HttpMethod.Post, "https://api.openai.com/v1/chat/completions") { Content = JsonContent.Create(body) };
            rq.Headers.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", khoa);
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
                if (r.TryGetProperty("usage", out var u))
                {
                    if (u.TryGetProperty("prompt_tokens", out var a)) vao = a.GetInt64();
                    if (u.TryGetProperty("completion_tokens", out var b)) ra = b.GetInt64();
                }
                string? s = null;
                if (r.TryGetProperty("choices", out var cs) && cs.GetArrayLength() > 0 && cs[0].TryGetProperty("message", out var m) && m.TryGetProperty("content", out var ct)) s = ct.GetString();
                s ??= ""; int i = s.IndexOf('{'), j = s.LastIndexOf('}');
                return (i >= 0 && j > i ? s[i..(j + 1)] : null, vao, ra, i >= 0 ? null : "ChatGPT không trả JSON");
            }
            catch (Exception ex) when (ex is not OperationCanceledException || !stop.IsCancellationRequested)
            {
                return (null, 0, 0, "Không kết nối được ChatGPT: " + (ex.Message.Length > 120 ? ex.Message[..120] : ex.Message));
            }
        }

        public static decimal ChiPhi(long vao, long ra) => (vao * 0.40m + ra * 1.60m) / 1_000_000m;   // gpt-4.1-mini tham khảo, USD
    }
}
