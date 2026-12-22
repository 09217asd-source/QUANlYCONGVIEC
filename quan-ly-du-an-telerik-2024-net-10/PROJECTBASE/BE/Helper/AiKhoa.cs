using Anthropic;
using ENCRYPT;
using System.Security.Cryptography;
using System.Text;

namespace BE.Helper
{
    /// <summary>
    /// 14/12/2026 — KHOÁ CLAUDE KHAI BÁO TRONG PHẦN MỀM (chủ dự án: «tích hợp công cụ cho tôi khai báo trong phần mềm, không cài trong app setting»; bảo mật, tránh lộ lọt).
    ///  - Quản trị hệ thống nhập khoá ở Cấu hình chung › «Claude hỗ trợ công việc». BE mã hoá AES-GCM NGAY khi nhận (dạng «ai1:…»), SQL chỉ giữ bản mã
    ///    + 4 ký tự cuối (bảng dbo.HT_AI_KHOA); khoá thật không bao giờ trả về trình duyệt, không ghi nhật ký. Khoá mã hoá nằm ở máy chủ BE
    ///    (biến môi trường SB_AI_KEY → SB_DB_KEY → chuỗi nhúng) — lấy được bản sao CSDL cũng không giải được nếu đặt SB_AI_KEY riêng.
    ///  - Thứ tự lấy khoá: CSDL (đã khai báo trong phần mềm) → biến môi trường ANTHROPIC_API_KEY (cách cũ, vẫn chạy). Công tắc HT_AI_KHOA.Bat = 0
    ///    tắt MỌI chức năng Claude (trợ lý, tách việc, cảnh báo trùng, tóm tắt) — các màn tự dùng phần không AI.
    ///  - Nhớ 5 phút; lưu / xoá khoá thì xoá bộ nhớ ngay. Dùng chung: CauHinhHeThongController.TroLy*.cs, AiCongViecService.
    /// SQL: DOCUMENTS/CongViec/ai_congviec_trung_tomtat_14-12.sql (bản 2).
    /// </summary>
    public static class AiKhoa
    {
        private const string KHOA_NHUNG = "SmartBee|ai|2026-12-14|khoa-ma-hoa-mac-dinh";
        private static readonly object _k = new();
        private static (string? khoa, DateTime luc) _nho;
        private static AnthropicClient? _client; private static string? _clientKhoa;

        private static byte[] KhoaMaHoa()
        {
            var k = Environment.GetEnvironmentVariable("SB_AI_KEY");
            if (string.IsNullOrWhiteSpace(k)) k = Environment.GetEnvironmentVariable("SB_DB_KEY");
            if (string.IsNullOrWhiteSpace(k)) k = KHOA_NHUNG;
            return SHA256.HashData(Encoding.UTF8.GetBytes("claude|" + k));
        }
        public static string MaHoa(string ban)
        {
            var b = Encoding.UTF8.GetBytes(ban); var nonce = RandomNumberGenerator.GetBytes(12); var ma = new byte[b.Length]; var the = new byte[16];
            using (var aes = new AesGcm(KhoaMaHoa(), 16)) aes.Encrypt(nonce, b, ma, the);
            var goi = new byte[28 + ma.Length];
            Buffer.BlockCopy(nonce, 0, goi, 0, 12); Buffer.BlockCopy(the, 0, goi, 12, 16); Buffer.BlockCopy(ma, 0, goi, 28, ma.Length);
            return "ai1:" + Convert.ToBase64String(goi);
        }
        public static string? GiaiMa(string? s)
        {
            if (string.IsNullOrWhiteSpace(s) || !s.StartsWith("ai1:", StringComparison.Ordinal)) return null;
            try
            {
                var goi = Convert.FromBase64String(s[4..]); if (goi.Length < 29) return null;
                var ban = new byte[goi.Length - 28];
                using var aes = new AesGcm(KhoaMaHoa(), 16); aes.Decrypt(goi.AsSpan(0, 12), goi.AsSpan(28), goi.AsSpan(12, 16), ban);
                return Encoding.UTF8.GetString(ban);
            }
            catch { return null; }   // khoá mã hoá máy chủ đã đổi → coi như chưa khai báo, quản trị nhập lại
        }

        /// <summary>Kiểm tra dạng khoá trước khi lưu (không gọi mạng).</summary>
        public static string? LoiDang(string? khoa)
        {
            khoa = khoa?.Trim();
            if (string.IsNullOrEmpty(khoa)) return "Chưa nhập khoá.";
            if (!khoa.StartsWith("sk-ant-", StringComparison.Ordinal) || khoa.Length < 30 || khoa.Length > 300 || khoa.Any(char.IsWhiteSpace))
                return "Khoá Claude không đúng dạng (bắt đầu bằng «sk-ant-»).";
            return null;
        }

        /// <summary>14/12: kiểm dạng khoá theo hãng — google «AIza…», openai «sk-…», còn lại Claude.</summary>
        public static string? LoiDangNcc(string? ncc, string? khoa)
        {
            khoa = khoa?.Trim();
            if (ncc != "google" && ncc != "openai") return LoiDang(khoa);
            if (string.IsNullOrEmpty(khoa)) return "Chưa nhập khoá.";
            if (khoa.Length < 20 || khoa.Length > 300 || khoa.Any(char.IsWhiteSpace)) return "Khoá không đúng dạng.";
            if (ncc == "google" && !khoa.StartsWith("AIza", StringComparison.Ordinal)) return "Khoá Google không đúng dạng (bắt đầu bằng «AIza»).";
            if (ncc == "openai" && (!khoa.StartsWith("sk-", StringComparison.Ordinal) || khoa.StartsWith("sk-ant-", StringComparison.Ordinal))) return "Khoá ChatGPT không đúng dạng (bắt đầu bằng «sk-»).";
            return null;
        }

        public static void XoaNho() { lock (_k) { _nho = default; _client = null; _clientKhoa = null; _ngungDen = DateTime.MinValue; _ngungLyDo = null; _tran = default; } }

        // ===================================================================================== HẾT TOKEN → DÙNG HÀM SẴN CÓ
        // 14/12/2026 (chủ dự án: «nếu hết token thì chuyển sang tổng hợp bình thường trên những hàm có sẵn của hệ thống»). Hai cơ chế:
        //  1) TRẦN TOKEN THÁNG của phần mềm (Cấu hình chung › Claude hỗ trợ công việc › Trần token/tháng, HT_CAUHINH_CHUNG 'AI_CONGVIEC'.TranTokenThang;
        //     đếm mọi lần gọi: lô nền + trợ lý tương tác ghi AI_CV_LO). Chạm trần → Client() trả null → mọi màn tự dùng phần không AI.
        //  2) CLAUDE BÁO HẾT (hết tiền nạp / chạm giới hạn chi tiêu ở Console / khoá bị thu hồi / quá tải kéo dài) → XetLoi() TẠM NGƯNG
        //     (hết tiền / khoá sai: 6 giờ; giới hạn tốc độ: 10 phút) → Client() trả null trong thời gian đó. Quản trị bấm «Thử kết nối» → bỏ tạm ngưng.
        //  Phần thay thế khi không có Claude (đã có sẵn): cảnh báo trùng = quy tắc SQL; tóm tắt tuần = bản số liệu SQL; trợ lý = tài liệu hướng dẫn;
        //  tách việc / chia đợt = bộ tách quy tắc trên máy; «Hôm nay của bạn», tóm tắt từng người, gợi ý việc tương tự = SQL (không dùng Claude).
        private static DateTime _ngungDen = DateTime.MinValue; private static string? _ngungLyDo;
        private static (bool het, long dung, long tran, DateTime luc) _tran;
        private static string _thuTu = "claude,google";

        /// <summary>14/12 (chủ dự án «cấu hình cho linh động gọi»): thứ tự gọi AI ở Cấu hình chung (AI_CONGVIEC.ThuTu) — «claude,google» (mặc định),
        /// «google,claude», «claude», «google», «» (chỉ hàm sẵn có). Hàm sẵn có luôn là bước cuối. Nhớ cùng chu kỳ 5 phút với trần token.</summary>
        public static string[] ThuTu(IServiceProvider sp) { TranToken(sp); lock (_k) return _thuTu.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries); }
        public static bool CoTrongThuTu(IServiceProvider sp, string ai) => ThuTu(sp).Contains(ai, StringComparer.OrdinalIgnoreCase);
        public static string ChuanThuTu(string? s)
        {
            if (s == null) return "claude,google";
            var ds = s.ToLowerInvariant().Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries).Where(x => x is "claude" or "google" or "openai").Distinct().ToArray();
            return string.Join(",", ds);
        }

        /// <summary>Đang tạm ngưng vì Claude báo hết / lỗi khoá (null = không).</summary>
        public static string? DangNgung { get { lock (_k) return _ngungDen > DateTime.UtcNow ? _ngungLyDo : null; } }

        /// <summary>Xét lỗi từ Claude: true = loại «hết token / hết tiền / khoá hỏng / quá tải» → đã tạm ngưng, nơi gọi chuyển sang phần không AI.</summary>
        public static bool XetLoi(Exception ex)
        {
            var e = ex as Anthropic.Exceptions.AnthropicApiException ?? ex.InnerException as Anthropic.Exceptions.AnthropicApiException;
            if (e == null) return false;
            var m = (e.Message ?? "").ToLowerInvariant();
            TimeSpan? ngung = null; string lyDo;
            if (e is Anthropic.Exceptions.AnthropicRateLimitException || m.Contains("rate limit") || m.Contains("overloaded"))
            { ngung = TimeSpan.FromMinutes(10); lyDo = "Claude đang quá tải / giới hạn tốc độ"; }
            else if (m.Contains("credit") || m.Contains("billing") || m.Contains("spend") || m.Contains("usage limit") || m.Contains("quota"))
            { ngung = TimeSpan.FromHours(6); lyDo = "Tài khoản Claude hết tiền nạp hoặc chạm giới hạn chi tiêu"; }
            else if (m.Contains("authentication") || m.Contains("api key") || m.Contains("api-key") || m.Contains("permission") || m.Contains("401") || m.Contains("403"))
            { ngung = TimeSpan.FromHours(6); lyDo = "Khoá Claude không hợp lệ hoặc đã bị thu hồi"; }
            else return false;
            lock (_k) { _ngungDen = DateTime.UtcNow + ngung.Value; _ngungLyDo = lyDo; }
            return true;
        }

        /// <summary>Đã chạm trần token tháng của phần mềm chưa (nhớ 5 phút; không đọc được → coi như chưa).</summary>
        public static (bool het, long dung, long tran) TranToken(IServiceProvider sp)
        {
            lock (_k) if (_tran.luc > DateTime.UtcNow.AddMinutes(-5)) return (_tran.het, _tran.dung, _tran.tran);
            long dung = 0, tran = 3_000_000;
            try
            {
                using var cn = MoKetNoi(sp);
                using var cmd = new Microsoft.Data.SqlClient.SqlCommand(@"DECLARE @c NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'AI_CONGVIEC'); SELECT
                    TranTk = ISNULL(TRY_CAST(JSON_VALUE(@c, '$.TranTokenThang') AS BIGINT), 3000000),
                    DungTk = CASE WHEN OBJECT_ID('dbo.AI_CV_LO') IS NULL THEN 0 ELSE (SELECT ISNULL(SUM(CAST(ISNULL(TokenVao,0) AS BIGINT) + ISNULL(TokenRa,0)), 0) FROM dbo.AI_CV_LO
                           WHERE NgayTao >= DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1) AND Loai NOT IN ('GOOGLE', 'OPENAI', 'TROLY')) END,
                    ThuTuAi = JSON_VALUE(@c, '$.ThuTu'), MoHinhGg = JSON_VALUE(@c, '$.MoHinhGoogle'), MoHinhOa = JSON_VALUE(@c, '$.MoHinhOpenAI')", cn);
                using var rd = cmd.ExecuteReader();
                if (rd.Read())
                {
                    tran = Convert.ToInt64(rd[0]); dung = Convert.ToInt64(rd[1]);
                    var tt = ChuanThuTu(rd.IsDBNull(2) ? null : rd.GetString(2));
                    lock (_k) _thuTu = tt;
                    AiGoogle.MoHinhCauHinh = rd.IsDBNull(3) ? null : rd.GetString(3);
                    AiOpenAi.MoHinhCauHinh = rd.IsDBNull(4) ? null : rd.GetString(4);
                }
            }
            catch { return (false, 0, tran); }
            var het = tran > 0 && dung >= tran;
            lock (_k) _tran = (het, dung, tran, DateTime.UtcNow);
            return (het, dung, tran);
        }

        /// <summary>Trần token tháng riêng của nhà cung cấp dự phòng ("google" / "openai"): (dung, tran, bat) — dòng AI_CV_LO Loai GOOGLE / OPENAI.</summary>
        public static (long dung, long tran, bool bat) TranNcc(IServiceProvider sp, string ai)
        {
            var loai = ai == "openai" ? "OPENAI" : "GOOGLE"; var kTran = ai == "openai" ? "TranTokenOpenAI" : "TranTokenGoogle";
            bool bat = CoTrongThuTu(sp, ai);
            try
            {
                using var cn = MoKetNoi(sp);
                using var cmd = new Microsoft.Data.SqlClient.SqlCommand(@"DECLARE @c NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'AI_CONGVIEC');
                    SELECT TranTk = ISNULL(TRY_CAST(JSON_VALUE(@c, '$.' + @kt) AS BIGINT), 3000000),
                           DungTk = CASE WHEN OBJECT_ID('dbo.AI_CV_LO') IS NULL THEN 0 ELSE (SELECT ISNULL(SUM(CAST(ISNULL(TokenVao,0) AS BIGINT) + ISNULL(TokenRa,0)), 0) FROM dbo.AI_CV_LO
                                  WHERE Loai = @l AND NgayTao >= DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)) END", cn);
                cmd.Parameters.AddWithValue("@kt", kTran); cmd.Parameters.AddWithValue("@l", loai);
                using var rd = cmd.ExecuteReader();
                if (rd.Read()) return (Convert.ToInt64(rd[1]), Convert.ToInt64(rd[0]), bat);
            }
            catch { }
            return (0, 3_000_000, bat);
        }
        public static (long dung, long tran, bool bat) TranGoogle(IServiceProvider sp) => TranNcc(sp, "google");

        /// <summary>Nhà cung cấp dự phòng ("google" / "openai") dùng được ngay: có khoá, không tạm ngưng, nằm trong thứ tự, chưa chạm trần riêng.</summary>
        public static bool SanSangNcc(IServiceProvider sp, string ai)
        {
            Lay(sp);   // nạp khoá Google / ChatGPT từ CSDL (nhớ 5 phút)
            var khoa = ai == "openai" ? AiOpenAi.Khoa : AiGoogle.Khoa; var ngung = ai == "openai" ? AiOpenAi.DangNgung : AiGoogle.DangNgung;
            if (khoa == null || ngung != null) return false;
            var t = TranNcc(sp, ai); return t.bat && (t.tran <= 0 || t.dung < t.tran);
        }

        /// <summary>Gọi nhà cung cấp dự phòng đồng bộ, trả JSON.</summary>
        public static Task<(string? text, long vao, long ra, string? loi)> HoiNcc(string ai, string heThong, string noiDung, int toiDa, CancellationToken stop)
            => ai == "openai" ? AiOpenAi.Hoi(heThong, noiDung, toiDa, stop) : AiGoogle.Hoi(heThong, noiDung, toiDa, stop);
        public static string MoHinhNcc(string ai) => ai == "openai" ? AiOpenAi.MoHinh : AiGoogle.MoHinh;

        /// <summary>
        /// 14/12: hỏi AI một lượt, trả JSON — đi lần lượt theo «Thứ tự gọi» (Claude → Google → ChatGPT, quản trị chọn ở Cấu hình chung);
        /// hãng nào hết token / lỗi khoá / tạm ngưng thì sang hãng sau. Nội dung che SĐT / email / số giấy tờ (AiGoogle.Che) cho mọi hãng.
        /// Không hãng nào dùng được → (null, null, lý do) để màn gọi dùng phần không AI. Token ghi vào trần tháng từng hãng.
        /// </summary>
        public static async Task<(string? text, string? ai, string? loi)> HoiJson(IServiceProvider sp, string nguon, string heThong, string noiDung, int toiDa, CancellationToken stop)
        {
            string? loiCuoi = null; noiDung = AiGoogle.Che(noiDung);
            foreach (var ai in ThuTu(sp))
            {
                if (ai == "claude")
                {
                    var client = Client(sp); if (client == null) { loiCuoi = DangNgung ?? "Claude chưa sẵn sàng"; continue; }
                    try
                    {
                        var p = new Anthropic.Models.Messages.MessageCreateParams
                        {
                            Model = MoHinhMacDinh(), MaxTokens = toiDa,
                            System = new List<Anthropic.Models.Messages.TextBlockParam> { new() { Text = heThong, CacheControl = new Anthropic.Models.Messages.CacheControlEphemeral() } },
                            OutputConfig = new Anthropic.Models.Messages.OutputConfig { Effort = Anthropic.Models.Messages.Effort.Low },
                            Messages = [new Anthropic.Models.Messages.UserMessageParam { Content = noiDung }],
                        };
                        var r = await client.Messages.Create(p, cancellationToken: stop);
                        GhiToken(sp, nguon, p.Model, r.Usage.InputTokens + (r.Usage.CacheReadInputTokens ?? 0) / 10, r.Usage.OutputTokens);
                        if (r.StopReason == "refusal") return (null, "Claude", "Câu này AI không trả lời.");
                        var sb = new StringBuilder(); foreach (var b in r.Content) if (b.TryPickText(out var t)) sb.Append(t.Text);
                        return (sb.ToString(), "Claude", null);
                    }
                    catch (Exception ex) when (ex is not OperationCanceledException) { XetLoi(ex); loiCuoi = "Claude lỗi"; continue; }
                }
                if (ai != "google" && ai != "openai") continue;
                if (!SanSangNcc(sp, ai)) { loiCuoi = TenNcc(ai) + " chưa sẵn sàng"; continue; }
                var (text, vao, ra, loi) = await HoiNcc(ai, heThong, noiDung, toiDa, stop);
                GhiToken(sp, nguon, MoHinhNcc(ai), vao, ra, ai == "openai" ? "OPENAI" : "GOOGLE");
                if (text != null) return (text, TenNcc(ai), null);
                loiCuoi = loi;
            }
            return (null, null, loiCuoi ?? "Chưa bật AI");
        }
        public static string TenNcc(string ai) => ai == "openai" ? "ChatGPT" : ai == "google" ? "Google Gemini" : "Claude";

        /// <summary>Chi phí tham khảo (USD) theo hãng + mô hình.</summary>
        public static decimal ChiPhi(string ai, string? moHinh, long vao, long ra) => ai == "google" ? AiGoogle.ChiPhi(vao, ra) : ai == "openai" ? AiOpenAi.ChiPhi(vao, ra)
            : moHinh != null && moHinh.Contains("haiku") ? (vao * 0.10m + ra * 0.50m) / 1_000_000m
            : moHinh != null && moHinh.Contains("sonnet") ? (vao * 2m + ra * 10m) / 1_000_000m : (vao * 4m + ra * 20m) / 1_000_000m;

        /// <summary>15/12 trợ lý hỏi đáp: các hãng gọi được ngay theo «Thứ tự gọi» (có khoá, đang bật, không tạm ngưng). Không xét trần tháng từng hãng vì trợ lý có trần RIÊNG.
        /// ban = có hãng đã khai khoá nhưng đang tạm ngưng.</summary>
        public static (List<string> ds, bool ban) HangTroLy(IServiceProvider sp)
        {
            var kc = Lay(sp); var ds = new List<string>(); bool ban = false;
            foreach (var ai in ThuTu(sp))
            {
                var (khoa, ngung) = ai == "openai" ? (AiOpenAi.Khoa, AiOpenAi.DangNgung) : ai == "google" ? (AiGoogle.Khoa, AiGoogle.DangNgung) : (kc, DangNgung);
                if (khoa == null) continue;
                if (ngung == null) ds.Add(ai); else ban = true;
            }
            return (ds, ban);
        }

        /// <summary>Ghi token của một lần gọi tương tác (trợ lý, tách việc, chia đợt…) vào AI_CV_LO — gộp theo ngày × nguồn — để tính chung trần tháng.</summary>
        public static void GhiToken(IServiceProvider sp, string nguon, string? moHinh, long vao, long ra, string loai = "TUONGTAC", decimal? usdSan = null)
        {
            if (vao + ra <= 0) return;
            try
            {
                decimal usd = usdSan ?? ChiPhi(loai == "GOOGLE" ? "google" : loai == "OPENAI" ? "openai" : "claude", moHinh, vao, ra);
                using var cn = MoKetNoi(sp);
                using var cmd = new Microsoft.Data.SqlClient.SqlCommand(@"IF OBJECT_ID('dbo.AI_CV_LO') IS NULL RETURN;
                    DECLARE @k NVARCHAR(200) = @l + N'|' + CONVERT(CHAR(10), GETDATE(), 23) + N'|' + @n;
                    UPDATE dbo.AI_CV_LO SET SoYeuCau = SoYeuCau + 1, TokenVao = ISNULL(TokenVao,0) + @v, TokenRa = ISNULL(TokenRa,0) + @r,
                           ChiPhiUSD = ISNULL(ChiPhiUSD,0) + @u, NgayXong = GETDATE() WHERE Khoa = @k AND Loai = @l;
                    IF @@ROWCOUNT = 0
                        INSERT dbo.AI_CV_LO (Loai, Khoa, MoHinh, SoYeuCau, TrangThai, TokenVao, TokenRa, ChiPhiUSD, NgayTao, NgayXong)
                        VALUES (@l, @k, @m, 1, 'XONG', @v, @r, @u, GETDATE(), GETDATE());
                    -- 15/12/2026 đo sử dụng theo đơn vị: +1 lượt AI cho đơn vị đang chọn của người gọi (job nền → «Hệ thống»)
                    IF OBJECT_ID('dbo.sp_HT_DonVi_SuKien_Ghi') IS NOT NULL BEGIN DECLARE @tong BIGINT = CAST(@v AS BIGINT) + @r; EXEC dbo.sp_HT_DonVi_SuKien_Ghi 'AI', @tong; END", cn);
                cmd.Parameters.AddWithValue("@n", nguon); cmd.Parameters.AddWithValue("@l", loai); cmd.Parameters.AddWithValue("@m", (object?)moHinh ?? DBNull.Value);
                cmd.Parameters.AddWithValue("@v", (int)Math.Min(vao, int.MaxValue)); cmd.Parameters.AddWithValue("@r", (int)Math.Min(ra, int.MaxValue));
                cmd.Parameters.AddWithValue("@u", usd);
                cmd.ExecuteNonQuery();
                lock (_k) _tran = default;   // đếm lại lần sau
            }
            catch { /* không ghi được thì thôi — không làm hỏng câu trả lời */ }
        }

        private static Microsoft.Data.SqlClient.SqlConnection MoKetNoi(IServiceProvider sp)
        {
            using var scope = sp.CreateScope();
            var enc = scope.ServiceProvider.GetRequiredService<IEncryptDecrypt>();
            var cfg = scope.ServiceProvider.GetRequiredService<IConfiguration>();
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext") ?? ""));
            cn.Open();
            return cn;
        }

        /// <summary>Khoá đang dùng (null = chưa có hoặc quản trị đã tắt Claude).</summary>
        public static string? Lay(IServiceProvider sp)
        {
            lock (_k) if (_nho.luc > DateTime.UtcNow.AddMinutes(-5)) return _nho.khoa;
            string? khoa = null; bool bat = true, coDong = false;
            try
            {
                using var scope = sp.CreateScope();
                var enc = scope.ServiceProvider.GetRequiredService<IEncryptDecrypt>();
                var cfg = scope.ServiceProvider.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext") ?? ""));
                cn.Open();
                // 14/12: Id 1 Claude · 2 Google · 3 ChatGPT — mỗi hãng một khoá riêng (khoá nhập ở màn hình ưu tiên hơn biến môi trường)
                using var cmd = new Microsoft.Data.SqlClient.SqlCommand("IF OBJECT_ID('dbo.HT_AI_KHOA') IS NOT NULL SELECT Id, KhoaMaHoa, Bat FROM dbo.HT_AI_KHOA WHERE Id IN (1, 2, 3)", cn);
                using var rd = cmd.ExecuteReader();
                string? kg = null, ko = null; bool bg = true, bo = true;
                while (rd.Read())
                {
                    int id = Convert.ToInt32(rd[0]); var k1 = GiaiMa(rd.IsDBNull(1) ? null : rd.GetString(1)); var b1 = rd.IsDBNull(2) || rd.GetBoolean(2);
                    if (id == 1) { coDong = true; khoa = k1; bat = b1; } else if (id == 2) { kg = k1; bg = b1; } else { ko = k1; bo = b1; }
                }
                AiGoogle.KhoaDb = kg; AiGoogle.BatDb = bg; AiOpenAi.KhoaDb = ko; AiOpenAi.BatDb = bo;
            }
            catch { /* CSDL chưa có bảng / lỗi tạm thời → dùng biến môi trường */ }
            if (!bat) khoa = null;
            else if (string.IsNullOrWhiteSpace(khoa)) khoa = Environment.GetEnvironmentVariable("ANTHROPIC_API_KEY");
            if (string.IsNullOrWhiteSpace(khoa)) khoa = null;
            _ = coDong;
            lock (_k) _nho = (khoa, DateTime.UtcNow);
            return khoa;
        }

        /// <summary>Client dùng chung (tạo lại khi khoá đổi). null = không có khoá / đã tắt.</summary>
        /// <param name="boQuaHet">true = vẫn trả client khi đang tạm ngưng / chạm trần (chỉ dùng cho «Thử kết nối» và nhận kết quả lô đã trả tiền).</param>
        public static AnthropicClient? Client(IServiceProvider sp, int giayCho = 30, int thuLai = 1, bool boQuaHet = false)
        {
            var k = Lay(sp); if (k == null) return null;
            if (!boQuaHet && (DangNgung != null || TranToken(sp).het || !CoTrongThuTu(sp, "claude"))) return null;   // 14/12: bỏ Claude khỏi thứ tự gọi → các màn dùng phần không AI   // 14/12: hết token → nơi gọi dùng phần không AI
            lock (_k)
            {
                if (_client == null || _clientKhoa != k) { _client = new AnthropicClient { ApiKey = k, Timeout = TimeSpan.FromSeconds(Math.Max(giayCho, 60)), MaxRetries = Math.Max(thuLai, 2) }; _clientKhoa = k; }
                return _client;
            }
        }

        public static string MoHinhMacDinh() => Environment.GetEnvironmentVariable("SB_AI_MODEL") is { Length: > 0 } m ? m : "claude-haiku-5-5";
    }
}
