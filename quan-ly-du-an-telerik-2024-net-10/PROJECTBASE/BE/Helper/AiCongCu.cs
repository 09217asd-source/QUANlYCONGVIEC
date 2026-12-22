using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace BE.Helper
{
    /// <summary>
    /// 15/12/2026 — HÃNG DỰ PHÒNG CHO TRỢ LÝ AI (Tìm kiếm toàn cục, Đợt 4): gọi Google Gemini / ChatGPT có CÔNG CỤ và CHẠY CHỮ DẦN.
    ///  - Cuộc hỏi đáp giữ ở dạng chung (Luot / Khoi), mỗi hãng tự đổi sang dạng của mình → đang trả lời dở mà một hãng lỗi thì hãng sau nhận tiếp
    ///    cùng câu hỏi + kết quả công cụ đã có, không tra lại số liệu. Claude vẫn gọi bằng SDK ở CauHinhHeThongController.TroLyHoiDap.cs.
    ///  - Khoá, mô hình, tạm ngưng dùng chung AiGoogle / AiOpenAi. Nội dung đưa vào đây đã che tên, SĐT, số giấy tờ; không có số tiền.
    ///  - Địa chỉ máy chủ đổi được bằng biến môi trường SB_GEMINI_URL / SB_OPENAI_URL (chỉ để thử với máy chủ giả).
    /// </summary>
    public static class AiCongCu
    {
        /// <summary>Một khối của AI: chu (chữ) · tool (lệnh gọi công cụ, Chu = tham số JSON) · nghi / nghikin (khối suy nghĩ, chỉ Claude).</summary>
        public sealed class Khoi { public string Loai = "", Id = "", Ten = "", Ky = ""; public StringBuilder Chu = new(); public JsonNode? Tho; }
        public sealed record KetQuaCc(string Id, string Ten, string NoiDung, bool Loi);
        /// <summary>Một lượt: người hỏi (Hoi) · AI trả lời cũ (Dap) · AI gọi công cụ (Khoi, Ai = hãng đã viết) · kết quả công cụ (Kq).</summary>
        public sealed class Luot { public string? Hoi, Dap; public string Ai = ""; public List<Khoi>? Khoi; public List<KetQuaCc>? Kq; }
        public sealed record CongCu(string Ten, string MoTa, Dictionary<string, object> ThamSo, string[] BatBuoc);
        /// <summary>Token cộng dồn từng lần gọi — giữ được cả khi gọi lỗi giữa chừng.</summary>
        public sealed class Dem { public long Vao, Ra; }

        private const int CHO_DAU = 30, CHO_DONG = 45, TOI_DA = 6000;   // TOI_DA gồm cả phần suy nghĩ của Gemini / ChatGPT
        private static readonly HttpClient _http = new() { Timeout = Timeout.InfiniteTimeSpan };

        /// <summary>Gọi Google / ChatGPT một lượt. Trả (khối, lý do dừng: end · tool_use · refusal). Lỗi → ném ra để nơi gọi sang hãng sau.</summary>
        public static Task<(List<Khoi> khoi, string dung)> Goi(string ai, string heThong, List<Luot> tin, IEnumerable<CongCu> cc, Dem dem, Func<string, Task> chay, CancellationToken stop)
            => ai == "openai" ? ChatGpt(heThong, tin, cc, dem, chay, stop) : Google(heThong, tin, cc, dem, chay, stop);

        private static JsonObject Schema(CongCu c)
        {
            var o = new JsonObject { ["type"] = "object", ["properties"] = JsonSerializer.SerializeToNode(c.ThamSo) };
            if (c.BatBuoc.Length > 0) o["required"] = JsonSerializer.SerializeToNode(c.BatBuoc);
            return o;
        }
        private static JsonNode ThamSo(Khoi k)
        {
            try { return JsonNode.Parse(k.Chu.Length == 0 ? "{}" : k.Chu.ToString()) as JsonObject ?? new JsonObject(); } catch (JsonException) { return new JsonObject(); }
        }
        private static JsonObject O(params (string, JsonNode?)[] x) { var o = new JsonObject(); foreach (var (k, v) in x) o[k] = v; return o; }

        /* ---------- Google Gemini ---------- */
        private static async Task<(List<Khoi>, string)> Google(string heThong, List<Luot> tin, IEnumerable<CongCu> cc, Dem dem, Func<string, Task> chay, CancellationToken stop)
        {
            var mh = AiGoogle.MoHinh; var ds = new JsonArray();
            foreach (var l in tin)
            {
                var parts = new JsonArray(); var vai = "user";
                if (l.Hoi != null) parts.Add(O(("text", l.Hoi)));
                else if (l.Dap != null) { vai = "model"; parts.Add(O(("text", l.Dap))); }
                else if (l.Kq != null) foreach (var k in l.Kq) parts.Add(O(("functionResponse", O(("name", k.Ten), ("response", O((k.Loi ? "error" : "result", k.NoiDung)))))));
                else if (l.Khoi != null)
                {
                    vai = "model"; bool dau = true;
                    foreach (var k in l.Khoi)
                    {
                        if (k.Loai is "nghi" or "nghikin") continue;
                        if (l.Ai == "google" && k.Tho != null) { parts.Add(k.Tho.DeepClone()); continue; }   // trả nguyên phần của Gemini, kể cả thoughtSignature
                        if (k.Loai == "chu") { if (k.Chu.Length > 0) parts.Add(O(("text", k.Chu.ToString()))); continue; }
                        var p = O(("functionCall", O(("name", k.Ten), ("args", ThamSo(k)))));
                        // Gemini 3 bắt buộc chữ ký ở lệnh đầu tiên; lệnh do hãng khác viết thì không có → dùng giá trị Google cho phép để bỏ qua kiểm tra
                        if (dau && mh.StartsWith("gemini-3", StringComparison.Ordinal)) p["thoughtSignature"] = "skip_thought_signature_validator";
                        dau = false; parts.Add(p);
                    }
                }
                if (parts.Count > 0) ds.Add(O(("role", vai), ("parts", parts)));
            }
            var ham = new JsonArray(); foreach (var c in cc) ham.Add(O(("name", c.Ten), ("description", c.MoTa), ("parameters", Schema(c))));
            var body = O(("systemInstruction", O(("parts", new JsonArray(O(("text", heThong)))))), ("contents", ds), ("tools", new JsonArray(O(("functionDeclarations", ham)))),
                         ("generationConfig", O(("maxOutputTokens", TOI_DA))));
            var goc = Environment.GetEnvironmentVariable("SB_GEMINI_URL") is { Length: > 0 } u0 ? u0.TrimEnd('/') : "https://generativelanguage.googleapis.com";
            using var rq = new HttpRequestMessage(HttpMethod.Post, $"{goc}/v1beta/models/{Uri.EscapeDataString(mh)}:streamGenerateContent?alt=sse") { Content = new StringContent(body.ToJsonString(), Encoding.UTF8, "application/json") };
            rq.Headers.Add("x-goog-api-key", AiGoogle.Khoa ?? throw new InvalidOperationException("Chưa có khoá Google"));

            var khoi = new List<Khoi>(); string? dung = null; long vao = 0, ra = 0;
            try
            {
                await DocSse(rq, AiGoogle.XetLoiHttp, async r =>
                {
                    if (r.TryGetProperty("error", out _)) throw new InvalidOperationException("Google báo lỗi giữa chừng");
                    if (r.TryGetProperty("usageMetadata", out var us)) { vao = L(us, "promptTokenCount"); ra = L(us, "candidatesTokenCount") + L(us, "thoughtsTokenCount"); }
                    if (r.TryGetProperty("promptFeedback", out var pf) && pf.TryGetProperty("blockReason", out _)) dung = "refusal";
                    if (!r.TryGetProperty("candidates", out var cs) || cs.GetArrayLength() == 0) return;
                    if (cs[0].TryGetProperty("content", out var ct) && ct.TryGetProperty("parts", out var ps))
                        foreach (var p in ps.EnumerateArray())
                        {
                            var tho = JsonNode.Parse(p.GetRawText());
                            if (p.TryGetProperty("functionCall", out var fc))
                            {
                                var k = new Khoi { Loai = "tool", Id = "gg_" + Guid.NewGuid().ToString("N"), Ten = S(fc, "name"), Tho = tho };
                                k.Chu.Append(fc.TryGetProperty("args", out var a) && a.ValueKind == JsonValueKind.Object ? a.GetRawText() : "{}"); khoi.Add(k);
                            }
                            else if (p.TryGetProperty("text", out var t))
                            {
                                bool nghi = p.TryGetProperty("thought", out var th) && th.ValueKind == JsonValueKind.True;
                                var k = new Khoi { Loai = nghi ? "nghi" : "chu", Tho = tho }; k.Chu.Append(t.GetString()); khoi.Add(k);
                                if (!nghi) await chay(t.GetString() ?? "");
                            }
                        }
                    if (cs[0].TryGetProperty("finishReason", out var fr)) dung = fr.GetString() switch
                    {
                        "STOP" or "MAX_TOKENS" => "end",
                        "SAFETY" or "PROHIBITED_CONTENT" or "BLOCKLIST" or "SPII" or "RECITATION" => "refusal",
                        var x => throw new InvalidOperationException("Google dừng: " + x),       // MALFORMED_FUNCTION_CALL… → sang hãng sau
                    };
                }, stop);
            }
            finally { dem.Vao += vao; dem.Ra += ra; }
            return Xong("Google", khoi, dung);
        }

        /* ---------- ChatGPT ---------- */
        private static async Task<(List<Khoi>, string)> ChatGpt(string heThong, List<Luot> tin, IEnumerable<CongCu> cc, Dem dem, Func<string, Task> chay, CancellationToken stop)
        {
            var ds = new JsonArray { O(("role", "system"), ("content", heThong)) };
            foreach (var l in tin)
            {
                if (l.Hoi != null) ds.Add(O(("role", "user"), ("content", l.Hoi)));
                else if (l.Dap != null) ds.Add(O(("role", "assistant"), ("content", l.Dap)));
                else if (l.Kq != null) foreach (var k in l.Kq) ds.Add(O(("role", "tool"), ("tool_call_id", k.Id), ("content", (k.Loi ? "LỖI: " : "") + k.NoiDung)));
                else if (l.Khoi != null)
                {
                    var goi = new JsonArray(); foreach (var k in l.Khoi.Where(x => x.Loai == "tool")) goi.Add(O(("id", k.Id), ("type", "function"), ("function", O(("name", k.Ten), ("arguments", ThamSo(k).ToJsonString())))));
                    var chu = string.Concat(l.Khoi.Where(x => x.Loai == "chu").Select(x => x.Chu.ToString()));
                    ds.Add(O(("role", "assistant"), ("content", chu.Length > 0 ? chu : null), ("tool_calls", goi)));
                }
            }
            var ham = new JsonArray(); foreach (var c in cc) ham.Add(O(("type", "function"), ("function", O(("name", c.Ten), ("description", c.MoTa), ("parameters", Schema(c))))));
            var body = O(("model", AiOpenAi.MoHinh), ("messages", ds), ("tools", ham), ("max_completion_tokens", TOI_DA), ("store", false), ("stream", true), ("stream_options", O(("include_usage", true))));
            var goc = Environment.GetEnvironmentVariable("SB_OPENAI_URL") is { Length: > 0 } u0 ? u0.TrimEnd('/') : "https://api.openai.com";
            using var rq = new HttpRequestMessage(HttpMethod.Post, goc + "/v1/chat/completions") { Content = new StringContent(body.ToJsonString(), Encoding.UTF8, "application/json") };
            rq.Headers.Authorization = new AuthenticationHeaderValue("Bearer", AiOpenAi.Khoa ?? throw new InvalidOperationException("Chưa có khoá ChatGPT"));

            var cChu = new Khoi { Loai = "chu" }; var tool = new SortedDictionary<int, Khoi>(); string? dung = null;
            await DocSse(rq, AiOpenAi.XetLoiHttp, async r =>
            {
                if (r.TryGetProperty("error", out var er) && er.ValueKind != JsonValueKind.Null) throw new InvalidOperationException("ChatGPT báo lỗi giữa chừng");
                if (r.TryGetProperty("usage", out var us) && us.ValueKind == JsonValueKind.Object) { dem.Vao += L(us, "prompt_tokens"); dem.Ra += L(us, "completion_tokens"); }
                if (!r.TryGetProperty("choices", out var cs) || cs.GetArrayLength() == 0) return;
                if (cs[0].TryGetProperty("delta", out var d) && d.ValueKind == JsonValueKind.Object)
                {
                    if (S(d, "refusal") != "") dung = "refusal";
                    if (S(d, "content") is { Length: > 0 } t) { cChu.Chu.Append(t); await chay(t); }
                    if (d.TryGetProperty("tool_calls", out var tc) && tc.ValueKind == JsonValueKind.Array)
                        foreach (var x in tc.EnumerateArray())
                        {
                            int i = (int)L(x, "index"); if (!tool.TryGetValue(i, out var k)) tool[i] = k = new Khoi { Loai = "tool" };
                            if (S(x, "id") is { Length: > 0 } id) k.Id = id;
                            if (x.TryGetProperty("function", out var f)) { k.Ten += S(f, "name"); k.Chu.Append(S(f, "arguments")); }
                        }
                }
                if (dung != "refusal" && S(cs[0], "finish_reason") is { Length: > 0 } fr) dung = fr == "content_filter" ? "refusal" : "end";
            }, stop);
            var khoi = new List<Khoi>(); if (cChu.Chu.Length > 0) khoi.Add(cChu); khoi.AddRange(tool.Values.Where(x => x.Ten != ""));
            return Xong("ChatGPT", khoi, dung);
        }

        private static (List<Khoi>, string) Xong(string ten, List<Khoi> khoi, string? dung)
        {
            if (dung == "refusal") return (khoi, dung);
            if (dung == null) throw new InvalidOperationException(ten + " ngắt giữa chừng");
            if (khoi.Any(x => x.Loai == "tool")) return (khoi, "tool_use");
            if (!khoi.Any(x => x.Loai == "chu" && x.Chu.Length > 0)) throw new InvalidOperationException(ten + " trả lời rỗng");
            return (khoi, "end");
        }
        private static string S(JsonElement e, string k) => e.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.String ? v.GetString() ?? "" : "";
        private static long L(JsonElement e, string k) => e.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.Number ? v.GetInt64() : 0;

        /// <summary>Đọc luồng «data: {…}». Quá CHO_DAU giây chưa có đầu trả lời / CHO_DONG giây không có dòng mới → coi là lỗi, sang hãng sau.</summary>
        private static async Task DocSse(HttpRequestMessage rq, Func<int, string, string> xetLoi, Func<JsonElement, Task> nhan, CancellationToken stop)
        {
            using var het = CancellationTokenSource.CreateLinkedTokenSource(stop); het.CancelAfter(TimeSpan.FromSeconds(CHO_DAU));
            try
            {
                using var rs = await _http.SendAsync(rq, HttpCompletionOption.ResponseHeadersRead, het.Token);
                if (!rs.IsSuccessStatusCode) throw new InvalidOperationException(xetLoi((int)rs.StatusCode, await rs.Content.ReadAsStringAsync(het.Token)));   // chỉ ném lý do ngắn, không kèm thân trả về
                using var sr = new StreamReader(await rs.Content.ReadAsStreamAsync(het.Token), Encoding.UTF8);
                while (true)
                {
                    het.CancelAfter(TimeSpan.FromSeconds(CHO_DONG));
                    var d = await sr.ReadLineAsync(het.Token); if (d == null) break;
                    if (!d.StartsWith("data:", StringComparison.Ordinal)) continue;
                    var s = d[5..].Trim(); if (s.Length == 0) continue; if (s == "[DONE]") break;
                    using var j = JsonDocument.Parse(s); await nhan(j.RootElement);
                }
            }
            catch (OperationCanceledException) when (!stop.IsCancellationRequested) { throw new TimeoutException("AI không trả lời kịp"); }
        }
    }
}
