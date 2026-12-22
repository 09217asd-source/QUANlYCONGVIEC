using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Data;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

namespace REPONSITORY.HETHONG
{
    // ===== TÍCH HỢP ZALO OA (06/12/2026) — «Tich hop zalo.docx», Kiến trúc 2 =====
    // Thiết kế + GAP: DOCUMENTS/HeThong/TichHop_Zalo_06-12.md · SQL: DOCUMENTS/HeThong/tichhop_zalo_06-12.sql
    // 4 thành phần theo tài liệu, dùng lại thứ sẵn có của SmartBee:
    //  1. Gia hạn token: ZaloScheduler (BackgroundService như ChuaChiScheduler) mỗi giờ; còn < 3 giờ → POST oauth v4 (refresh token dùng 1 lần,
    //     khoá sp_getapplock để nhiều máy chủ không dùng trùng). Token lưu HT_CAUHINH_CHUNG 'ZALO_OA_TOKEN' — KHÔNG ghi cứng trong code.
    //  2. Webhook: api/cauhinhhethong/zalo-webhook (AllowAnonymous) chỉ kiểm chữ ký + ghi HT_ZALO_WEBHOOK_LOG rồi trả 200 ngay;
    //     ZaloScheduler xử lý hàng đợi (được đánh thức ngay sau khi nhận), tải ảnh/tệp về BE «Files/Zalo/yyyyMM».
    //  3. Gửi tin: openapi v3 message/cs (văn bản, ảnh, tệp), user/detail lấy hồ sơ khách; ngoài 48 giờ → ZNS (nếu cấu hình mẫu).
    //  4. Thời gian thực: SignalR NotificationHub sẵn có (INotificationHub, Action = "ZALO") → hộp thư sb-zalo.js tự tải lại.
    // 06/12/2026 khuya — Thông báo nhanh (LoaiNhac TBNHANH, DaAn = 1 để không lẫn hộp nhắc việc cũ) cũng gửi kèm Zalo khi ceo thêm «TBNHANH» vào LoaiNhac; bỏ thông báo đã thu hồi.
    // Gắn luồng thông báo sẵn có: lời nhắc DUAN_THONGBAO_NHACVIEC (chuông) của nhân viên đã liên kết Zalo được gửi kèm qua Zalo OA;
    // mọi lần gửi ghi HT_ZALO_TINNHAN (nhật ký gửi: trạng thái, lỗi). Quyền: cấu hình = CEO; hộp thư = CEO + «Người xử lý» do CEO chọn.
    public interface IZaloService
    {
        object CauHinhDoc();
        object CauHinhLuu(string json);
        object KiemTra();
        object LamMoiToken(bool batBuoc);
        void NhanWebhook(string body, string? chuKy);
        int XuLyWebhook();
        int GuiThongBao();
        object HopThu(string json);
        object LienKet(string json);
    }

    [RegisterClassAsTransient]
    public class ZaloService : IZaloService
    {
        private const string OAUTH = "https://oauth.zaloapp.com/v4/oa/access_token";
        private const string API = "https://openapi.zalo.me/";
        private const string ZNS = "https://business.openapi.zalo.me/message/template";
        private static readonly HttpClient _http = new() { Timeout = TimeSpan.FromSeconds(20), MaxResponseContentBufferSize = 30_000_000 };
        private static readonly Regex _ma = new(@"^\s*SB[\s\-_]?([A-Z0-9]{6})\s*$", RegexOptions.IgnoreCase | RegexOptions.Compiled);

        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        private readonly INotificationHub _hub; private readonly IHostEnvironment _env;
        public ZaloService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx, INotificationHub hub, IHostEnvironment env)
        { _enc = enc; _config = config; _ctx = ctx; _hub = hub; _env = env; }

        // ---------- tiện ích DB ----------
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v ?? DBNull.Value;
        private static List<Dictionary<string, object?>> Ds(SqlConnection cn, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private static int Chay(SqlConnection cn, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            return cmd.ExecuteNonQuery();
        }
        private static object? MotGiaTri(SqlConnection cn, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            var v = cmd.ExecuteScalar(); return v == DBNull.Value ? null : v;
        }
        private static JObject DocKhoa(SqlConnection cn, string khoa)
        {
            var s = MotGiaTri(cn, "SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @k", ("@k", khoa)) as string;
            try { return P(s); } catch { return new JObject(); }
        }
        private static void GhiKhoa(SqlConnection cn, string khoa, JObject g, string nguoi)
        {
            if (Chay(cn, "UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @g, NguoiSua = @n, NgaySua = GETDATE() WHERE Khoa = @k", ("@k", khoa), ("@g", g.ToString(Newtonsoft.Json.Formatting.None)), ("@n", nguoi)) == 0)
                Chay(cn, "INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES (@k, @g, @n)", ("@k", khoa), ("@g", g.ToString(Newtonsoft.Json.Formatting.None)), ("@n", nguoi));
        }
        /// <summary>Đọc JSON giữ nguyên chuỗi (không tự đổi chuỗi dạng ngày thành Date).</summary>
        private static JObject P(string? s)
        {
            if (string.IsNullOrWhiteSpace(s)) return new JObject();
            using var rd = new Newtonsoft.Json.JsonTextReader(new StringReader(s)) { DateParseHandling = Newtonsoft.Json.DateParseHandling.None };
            return JObject.Load(rd);
        }
        private static string S(JToken? t, string k) => t?[k]?.Type is JTokenType.String or JTokenType.Integer or JTokenType.Float or JTokenType.Boolean ? t[k]!.ToString() : "";
        private static bool B(JToken? t, string k, bool macDinh = false) => t?[k]?.Type == JTokenType.Boolean ? t[k]!.Value<bool>() : macDinh;
        private static DateTime Gio() => REPONSITORY.DUAN.BanTinViecScheduler.GioVN();
        private static string Cat(string? s, int n) => string.IsNullOrEmpty(s) ? "" : (s.Length > n ? s[..n] : s);

        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();
        private bool LaCeo => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(_ctx.HttpContext, "cauhinhhethong_zalocontroller");   // 12/12/2026 P1-1: ceo hoặc chức năng «Cấu hình hệ thống · Zalo OA»
        private static Guid? TaiKhoanId(SqlConnection cn, string user) => MotGiaTri(cn, "SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0", ("@u", user)) as Guid?;
        private static bool DuocXuLy(JObject cfg, Guid? me, string user) =>
            string.Equals(user, "ceo", StringComparison.OrdinalIgnoreCase)
            || (me != null && (cfg["NguoiXuLy"] as JArray ?? new JArray()).Any(x => Guid.TryParse(x.ToString(), out var g) && g == me));

        // ================================================================ 1. TOKEN ================================================================
        /// <summary>Access token còn hạn; còn dưới 3 giờ thì làm mới trước. Chưa cấu hình → lỗi rõ ràng.</summary>
        private string AccessToken(SqlConnection cn)
        {
            var tk = DocKhoa(cn, "ZALO_OA_TOKEN");
            var het = DateTime.TryParse(S(tk, "HetHan"), out var d) ? d : DateTime.MinValue;
            if (het < Gio().AddHours(3) && S(tk, "RefreshToken") != "") { LamMoiToken(false); tk = DocKhoa(cn, "ZALO_OA_TOKEN"); }
            var a = S(tk, "AccessToken");
            if (a == "") throw new Exception("Chưa có Access Token Zalo OA — CEO nhập ở Hệ thống › Cấu hình › Cấu hình chung › Zalo OA.");
            return a;
        }

        public object LamMoiToken(bool batBuoc)
        {
            using var cn = Mo();
            // refresh token chỉ dùng được 1 lần → khoá chung để nhiều máy chủ / nhiều luồng không cùng làm mới
            using (var k = new SqlCommand("DECLARE @r INT; EXEC @r = sp_getapplock @Resource = 'ZALO_OA_TOKEN', @LockMode = 'Exclusive', @LockOwner = 'Session', @LockTimeout = 30000; SELECT @r", cn))
                if (Convert.ToInt32(k.ExecuteScalar()) < 0) throw new Exception("Đang có tiến trình khác làm mới token, thử lại sau.");
            try
            {
                var cfg = DocKhoa(cn, "ZALO_OA"); var tk = DocKhoa(cn, "ZALO_OA_TOKEN");
                var het = DateTime.TryParse(S(tk, "HetHan"), out var d) ? d : DateTime.MinValue;
                if (!batBuoc && het > Gio().AddHours(3) && S(tk, "AccessToken") != "") return new { DaLamMoi = false, HetHan = het };
                if (!batBuoc && (!B(cfg, "Bat") || S(tk, "RefreshToken") == "")) return new { DaLamMoi = false, HetHan = het };
                if (S(cfg, "AppId") == "" || S(cfg, "SecretKey") == "" || S(tk, "RefreshToken") == "")
                    throw new Exception("Thiếu App ID / Secret Key / Refresh Token Zalo.");
                using var rq = new HttpRequestMessage(HttpMethod.Post, OAUTH)
                {
                    Content = new FormUrlEncodedContent(new Dictionary<string, string> { ["refresh_token"] = S(tk, "RefreshToken"), ["app_id"] = S(cfg, "AppId"), ["grant_type"] = "refresh_token" })
                };
                rq.Headers.TryAddWithoutValidation("secret_key", S(cfg, "SecretKey"));
                JObject kq;
                try { using var rs = _http.Send(rq); kq = P(new StreamReader(rs.Content.ReadAsStream()).ReadToEnd()); }
                catch (Exception ex) { tk["Loi"] = "Không gọi được Zalo: " + Cat(ex.Message, 300); tk["LoiLuc"] = Gio(); GhiKhoa(cn, "ZALO_OA_TOKEN", tk, "zalo-tudong"); throw new Exception(S(tk, "Loi")); }
                if (S(kq, "access_token") == "")
                {
                    tk["Loi"] = Cat("Zalo từ chối làm mới token: " + (S(kq, "error_description") != "" ? S(kq, "error_description") : S(kq, "error_name") != "" ? S(kq, "error_name") : kq.ToString(Newtonsoft.Json.Formatting.None)), 500);
                    tk["LoiLuc"] = Gio(); GhiKhoa(cn, "ZALO_OA_TOKEN", tk, "zalo-tudong"); throw new Exception(S(tk, "Loi"));
                }
                var giay = int.TryParse(S(kq, "expires_in"), out var g) && g > 0 ? g : 90000;
                var moi = new JObject
                {
                    ["AccessToken"] = S(kq, "access_token"),
                    ["RefreshToken"] = S(kq, "refresh_token") != "" ? S(kq, "refresh_token") : S(tk, "RefreshToken"),
                    ["HetHan"] = Gio().AddSeconds(giay).ToString("yyyy-MM-ddTHH:mm:ss"),
                    ["LamMoiLuc"] = Gio().ToString("yyyy-MM-ddTHH:mm:ss"),
                    ["RefreshNhapLuc"] = tk["RefreshNhapLuc"] ?? Gio().ToString("yyyy-MM-ddTHH:mm:ss")
                };
                if (S(kq, "refresh_token") != "") moi["RefreshNhapLuc"] = Gio().ToString("yyyy-MM-ddTHH:mm:ss");
                GhiKhoa(cn, "ZALO_OA_TOKEN", moi, "zalo-tudong");
                return new { DaLamMoi = true, HetHan = moi["HetHan"]!.ToString() };
            }
            finally
            {
                try { using var r = new SqlCommand("EXEC sp_releaseapplock @Resource = 'ZALO_OA_TOKEN', @LockOwner = 'Session'", cn); r.ExecuteNonQuery(); } catch { }
            }
        }

        // ================================================================ GỌI ZALO ================================================================
        private static JObject GoiZalo(HttpMethod m, string url, string token, HttpContent? noiDung = null)
        {
            using var rq = new HttpRequestMessage(m, url) { Content = noiDung };
            rq.Headers.TryAddWithoutValidation("access_token", token);
            using var rs = _http.Send(rq);
            var chu = new StreamReader(rs.Content.ReadAsStream()).ReadToEnd();
            try { return P(chu); } catch { return new JObject { ["error"] = -1, ["message"] = "HTTP " + (int)rs.StatusCode + ": " + Cat(chu, 300) }; }
        }
        private static string LoiZalo(JObject r) => r["error"] != null && r["error"]!.ToString() != "0" ? "Zalo lỗi " + r["error"] + ": " + S(r, "message") : "";
        private static StringContent Json(JObject o) => new(o.ToString(Newtonsoft.Json.Formatting.None), Encoding.UTF8, "application/json");

        /// <summary>Gửi tin tư vấn (cửa sổ 48 giờ). Trả msg_id hoặc ném lỗi Zalo.</summary>
        private static string GuiCs(string token, string userId, JObject message)
        {
            var r = GoiZalo(HttpMethod.Post, API + "v3.0/oa/message/cs", token, Json(new JObject { ["recipient"] = new JObject { ["user_id"] = userId }, ["message"] = message }));
            var loi = LoiZalo(r); if (loi != "") throw new Exception(loi);
            return S(r["data"], "message_id");
        }
        private static string TaiLen(string token, string loai, string ten, byte[] du)
        {
            using var form = new MultipartFormDataContent();
            var f = new ByteArrayContent(du); form.Add(f, "file", ten);
            var r = GoiZalo(HttpMethod.Post, API + "v2.0/oa/upload/" + (loai == "image" ? "image" : "file"), token, form);
            var loi = LoiZalo(r); if (loi != "") throw new Exception(loi);
            var id = loai == "image" ? S(r["data"], "attachment_id") : S(r["data"], "token");
            if (id == "") throw new Exception("Zalo không trả mã tệp.");
            return id;
        }
        private void LayHoSo(SqlConnection cn, string token, string zuid)
        {
            try
            {
                var r = GoiZalo(HttpMethod.Get, API + "v3.0/oa/user/detail?data=" + Uri.EscapeDataString("{\"user_id\":\"" + zuid + "\"}"), token);
                if (LoiZalo(r) != "") return;
                var d = r["data"]; var anh = S(d, "avatar"); if (anh == "") anh = S(d?["avatars"], "240");
                Chay(cn, "UPDATE dbo.HT_ZALO_HOITHOAI SET TenHienThi = COALESCE(NULLIF(@t, ''), TenHienThi), AnhDaiDien = COALESCE(NULLIF(@a, ''), AnhDaiDien), SoDienThoai = COALESCE(NULLIF(@p, ''), SoDienThoai), NgaySua = GETDATE() WHERE ZaloUserId = @z",
                    ("@t", Cat(S(d, "display_name"), 256)), ("@a", Cat(anh, 1000)), ("@p", Cat(S(d?["shared_info"], "phone"), 32)), ("@z", zuid));
            }
            catch { /* hồ sơ không bắt buộc */ }
        }

        // ================================================================ 2. WEBHOOK ================================================================
        public void NhanWebhook(string body, string? chuKy)
        {
            using var cn = Mo();
            var cfg = DocKhoa(cn, "ZALO_OA");
            JObject? o = null; try { o = P(body); } catch { }
            var suKien = Cat(S(o, "event_name"), 64);
            // Chữ ký Zalo: X-ZEvent-Signature = "mac=" + SHA256(appId + body + timestamp + OA secret key)
            bool hop = false; string? loi = null;
            if (o == null) loi = "Dữ liệu không phải JSON.";
            else if (!B(cfg, "Bat")) loi = "Tích hợp Zalo đang tắt — chỉ ghi nhận, không xử lý.";
            else if (S(o, "app_id") != "" && S(cfg, "AppId") != "" && S(o, "app_id") != S(cfg, "AppId")) loi = "Sai App ID.";
            else if (B(cfg, "KiemChuKy", true))
            {
                if (S(cfg, "OaSecretKey") == "") loi = "Chưa nhập OA Secret Key để kiểm chữ ký.";
                else
                {
                    var mac = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(S(cfg, "AppId") + body + S(o, "timestamp") + S(cfg, "OaSecretKey")))).ToLowerInvariant();
                    var nhan = (chuKy ?? "").Trim(); if (nhan.StartsWith("mac=", StringComparison.OrdinalIgnoreCase)) nhan = nhan[4..];
                    hop = CryptographicOperations.FixedTimeEquals(Encoding.ASCII.GetBytes(mac), Encoding.ASCII.GetBytes(nhan.ToLowerInvariant()));
                    if (!hop) loi = "Sai chữ ký X-ZEvent-Signature (bỏ qua).";
                }
            }
            else hop = true;
            Chay(cn, "INSERT dbo.HT_ZALO_WEBHOOK_LOG (SuKien, DuLieu, ChuKyHopLe, DaXuLy, Loi) VALUES (@s, @d, @h, @x, @l)",
                ("@s", suKien), ("@d", Cat(body, 200_000)), ("@h", hop && loi == null), ("@x", loi != null), ("@l", loi));
            if (loi == null) ZaloScheduler.DanhThuc();
        }

        public int XuLyWebhook()
        {
            using var cn = Mo();
            var cfg = DocKhoa(cn, "ZALO_OA");
            if (!B(cfg, "Bat")) return 0;
            var ds = Ds(cn, "SELECT TOP 50 Id, DuLieu FROM dbo.HT_ZALO_WEBHOOK_LOG WITH (READPAST) WHERE DaXuLy = 0 AND ChuKyHopLe = 1 ORDER BY Id");
            if (ds.Count == 0) return 0;
            string? token = null; try { token = AccessToken(cn); } catch { }
            var baoNguoi = new HashSet<string>(StringComparer.OrdinalIgnoreCase); int n = 0;
            foreach (var d in ds)
            {
                // nhận việc: chỉ 1 máy chủ xử lý một bản ghi
                if (Chay(cn, "UPDATE dbo.HT_ZALO_WEBHOOK_LOG SET DaXuLy = 1, XuLyLuc = GETDATE() WHERE Id = @i AND DaXuLy = 0", ("@i", d["Id"])) == 0) continue;
                string? loi = null;
                try { XuLyMot(cn, cfg, token, P(Convert.ToString(d["DuLieu"]) ?? "{}"), baoNguoi); n++; }
                catch (Exception ex) { loi = Cat(ex.Message, 1000); }
                if (loi != null) Chay(cn, "UPDATE dbo.HT_ZALO_WEBHOOK_LOG SET Loi = @l WHERE Id = @i", ("@l", loi), ("@i", d["Id"]));
            }
            BaoHopThu(cn, cfg, baoNguoi);
            return n;
        }

        private Guid HoiThoai(SqlConnection cn, string zuid, string? token, bool quanTam = true)
        {
            var id = MotGiaTri(cn, "SELECT Id FROM dbo.HT_ZALO_HOITHOAI WHERE ZaloUserId = @z", ("@z", zuid)) as Guid?;
            if (id != null) return id.Value;
            var moi = Guid.NewGuid();
            try { Chay(cn, "INSERT dbo.HT_ZALO_HOITHOAI (Id, ZaloUserId, DangQuanTam) VALUES (@i, @z, @q)", ("@i", moi), ("@z", zuid), ("@q", quanTam)); }
            catch (SqlException) { return (Guid)MotGiaTri(cn, "SELECT Id FROM dbo.HT_ZALO_HOITHOAI WHERE ZaloUserId = @z", ("@z", zuid))!; }   // máy chủ khác vừa tạo
            if (token != null) LayHoSo(cn, token, zuid);
            return moi;
        }

        private void XuLyMot(SqlConnection cn, JObject cfg, string? token, JObject o, HashSet<string> baoNguoi)
        {
            var ev = S(o, "event_name");
            var luc = long.TryParse(S(o, "timestamp"), out var ms) && ms > 0 ? DateTimeOffset.FromUnixTimeMilliseconds(ms).ToOffset(TimeSpan.FromHours(7)).DateTime : Gio();
            if (ev == "follow" || ev == "unfollow")
            {
                var zuid = S(o["follower"], "id"); if (zuid == "") return;
                var id = HoiThoai(cn, zuid, token, ev == "follow");
                Chay(cn, "UPDATE dbo.HT_ZALO_HOITHOAI SET DangQuanTam = @q, NgaySua = GETDATE() WHERE Id = @i", ("@q", ev == "follow"), ("@i", id));
                return;
            }
            if (ev == "user_seen_message" || ev == "user_received_message")
            {
                var ids = (o["message"]?["msg_ids"] as JArray)?.Select(x => x.ToString()).Where(x => x != "").ToList() ?? new();
                if (ids.Count > 0)
                    Chay(cn, "UPDATE dbo.HT_ZALO_TINNHAN SET TrangThai = @t, NgayCapNhat = GETDATE() WHERE Huong = 'OUT' AND TrangThai IN ('DAGUI', 'DAXEM') AND ZaloMsgId IN (SELECT value FROM OPENJSON(@j))",
                        ("@t", ev == "user_seen_message" ? "DAXEM" : "DAGUI"), ("@j", new JArray(ids).ToString(Newtonsoft.Json.Formatting.None)));
                return;
            }
            bool vao = ev.StartsWith("user_send_"), ra = ev.StartsWith("oa_send_");
            if (!vao && !ra) return;   // sự kiện khác: chỉ lưu nhật ký
            var zu = vao ? S(o["sender"], "id") : S(o["recipient"], "id"); if (zu == "") return;
            var msg = o["message"]; var msgId = Cat(S(msg, "msg_id"), 128);
            if (msgId != "" && MotGiaTri(cn, "SELECT 1 FROM dbo.HT_ZALO_TINNHAN WHERE ZaloMsgId = @m", ("@m", msgId)) != null) return;   // Zalo gửi lại
            var loai = ev.Replace("user_send_", "").Replace("oa_send_", ""); if (loai == "gif") loai = "image";
            var chu = S(msg, "text"); string? tepGoc = null, tepTen = null, tepUrl = null;
            var at = (msg?["attachments"] as JArray)?.FirstOrDefault();
            if (at != null)
            {
                var p = at["payload"];
                tepGoc = S(p, "url") != "" ? S(p, "url") : S(p, "thumbnail"); tepTen = S(p, "name");
                if (loai == "location") { var c = p?["coordinates"]; chu = (chu + " " + S(c, "latitude") + "," + S(c, "longitude")).Trim(); tepGoc = null; }
                if (loai == "link") { chu = (chu + " " + S(p, "url")).Trim(); tepGoc = null; }
                if (!string.IsNullOrEmpty(tepGoc) && (loai == "image" || loai == "file")) tepUrl = TaiVe(tepGoc, tepTen);
            }
            var hid = HoiThoai(cn, zu, token);
            var tom = loai == "text" ? chu : loai == "image" ? "[Ảnh] " + chu : loai == "file" ? "[Tệp] " + (tepTen ?? "") : loai == "sticker" ? "[Nhãn dán]" : loai == "location" ? "[Vị trí]" : chu;
            try
            {
                Chay(cn, "INSERT dbo.HT_ZALO_TINNHAN (HoiThoaiId, ZaloMsgId, Huong, Loai, NoiDung, TepUrl, TepGoc, TepTen, Nguon, TrangThai, NgayTao) VALUES (@h, NULLIF(@m, ''), @d, @l, @c, @u, @g, @t, @n, 'DAGUI', @luc)",
                    ("@h", hid), ("@m", msgId), ("@d", vao ? "IN" : "OUT"), ("@l", Cat(loai, 20)), ("@c", chu), ("@u", tepUrl), ("@g", Cat(tepGoc, 2000)), ("@t", Cat(tepTen, 500)), ("@n", vao ? "KHACH" : "OA"), ("@luc", luc));
            }
            catch (SqlException ex) when (ex.Number is 2601 or 2627) { return; }
            Chay(cn, vao
                ? "UPDATE dbo.HT_ZALO_HOITHOAI SET TinCuoi = @c, TinCuoiLuc = @luc, TinKhachCuoiLuc = @luc, SoChuaDoc = SoChuaDoc + 1, TrangThai = CASE WHEN TrangThai = 2 THEN 0 ELSE TrangThai END, DangQuanTam = 1, NgaySua = GETDATE() WHERE Id = @h"
                : "UPDATE dbo.HT_ZALO_HOITHOAI SET TinCuoi = @c, TinCuoiLuc = @luc, NgaySua = GETDATE() WHERE Id = @h",
                ("@c", Cat(tom, 500)), ("@luc", luc), ("@h", hid));
            if (!vao) return;
            foreach (var u in NguoiNhanHopThu(cn, cfg, hid)) baoNguoi.Add(u);
            // nhân viên nhắn mã «SB-xxxxxx» → liên kết tài khoản SmartBee để nhận thông báo qua Zalo
            var m = loai == "text" ? _ma.Match(chu) : Match.Empty;
            if (m.Success)
            {
                var ma = m.Groups[1].Value.ToUpperInvariant();
                var tk = Ds(cn, @"SELECT TOP 1 l.TaiKhoanId, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen FROM dbo.HT_ZALO_LIENKET l JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
                                  WHERE l.MaXacNhan = @m AND l.MaHetHan >= GETDATE()", ("@m", ma)).FirstOrDefault();
                string traLoi;
                if (tk == null) traLoi = "Mã liên kết SmartBee không đúng hoặc đã hết hạn. Vui lòng lấy mã mới trong SmartBee.";
                else
                {
                    Chay(cn, "UPDATE dbo.HT_ZALO_LIENKET SET ZaloUserId = NULL, NgaySua = GETDATE() WHERE ZaloUserId = @z AND TaiKhoanId <> @t", ("@z", zu), ("@t", tk["TaiKhoanId"]));
                    Chay(cn, "UPDATE dbo.HT_ZALO_LIENKET SET ZaloUserId = @z, LienKetLuc = GETDATE(), MaXacNhan = NULL, MaHetHan = NULL, NhanThongBao = 1, NgaySua = GETDATE() WHERE TaiKhoanId = @t", ("@z", zu), ("@t", tk["TaiKhoanId"]));
                    traLoi = "Đã liên kết Zalo với tài khoản SmartBee của " + tk["HoTen"] + ". Bạn sẽ nhận thông báo SmartBee qua Zalo OA này.";
                }
                if (token != null) GhiGui(cn, hid, null, "LIENKET", null, "text", traLoi, () => GuiCs(token, zu, new JObject { ["text"] = traLoi }));
            }
        }

        /// <summary>Tải ảnh/tệp từ link tạm của Zalo về BE wwwroot/Files/Zalo/yyyyMM (xem bằng sbXemTepUrl «Files/…»). Lỗi → giữ link gốc.</summary>
        private string? TaiVe(string url, string? ten)
        {
            try
            {
                if (!Uri.TryCreate(url, UriKind.Absolute, out var u) || u.Scheme != Uri.UriSchemeHttps) return null;
                using var rs = _http.GetAsync(u, HttpCompletionOption.ResponseHeadersRead).GetAwaiter().GetResult();
                if (!rs.IsSuccessStatusCode || (rs.Content.Headers.ContentLength ?? 0) > 25_000_000) return null;
                var du = rs.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult();
                var mr = Path.GetExtension(ten ?? "").ToLowerInvariant();
                if (mr == "" || mr.Length > 6) mr = Path.GetExtension(u.AbsolutePath).ToLowerInvariant();
                if (mr == "" || mr.Length > 6 || !Regex.IsMatch(mr, @"^\.[a-z0-9]+$")) mr = (rs.Content.Headers.ContentType?.MediaType ?? "") switch { "image/png" => ".png", "image/gif" => ".gif", "image/webp" => ".webp", "application/pdf" => ".pdf", _ => ".jpg" };
                if (mr is ".exe" or ".bat" or ".cmd" or ".js" or ".html" or ".htm" or ".svg" or ".aspx" or ".cshtml") mr += ".bin";
                var thang = Gio().ToString("yyyyMM");
                var thuMuc = Path.Combine(_env.ContentRootPath, "wwwroot", "Files", "Zalo", thang);
                Directory.CreateDirectory(thuMuc);
                var tenTep = Guid.NewGuid().ToString("N") + mr;
                File.WriteAllBytes(Path.Combine(thuMuc, tenTep), du);
                return "Files/Zalo/" + thang + "/" + tenTep;
            }
            catch { return null; }
        }

        /// <summary>Ghi 1 dòng nhật ký gửi trước (CHO), gửi, rồi cập nhật DAGUI / LOI. Trả msg_id hoặc null nếu lỗi.</summary>
        /// <param name="chiMotLan">true: đã có dòng nhật ký cùng NguonId (máy chủ khác đã nhận) thì không gửi, trả null + boQua = true</param>
        private static string? GhiGui(SqlConnection cn, Guid hoiThoaiId, Guid? nguoiGui, string nguon, Guid? nguonId, string loai, string? noiDung, Func<string> gui, string? tepUrl = null, string? tepTen = null, bool chiMotLan = false)
            => GhiGui(cn, hoiThoaiId, nguoiGui, nguon, nguonId, loai, noiDung, gui, out _, tepUrl, tepTen, chiMotLan);
        private static string? GhiGui(SqlConnection cn, Guid hoiThoaiId, Guid? nguoiGui, string nguon, Guid? nguonId, string loai, string? noiDung, Func<string> gui, out bool boQua, string? tepUrl = null, string? tepTen = null, bool chiMotLan = false)
        {
            var id = Guid.NewGuid(); boQua = false;
            if (Chay(cn, "INSERT dbo.HT_ZALO_TINNHAN (Id, HoiThoaiId, Huong, Loai, NoiDung, TepUrl, TepTen, NguoiGuiId, Nguon, NguonId, TrangThai) SELECT @i, @h, 'OUT', @l, @c, @u, @t, @g, @n, @ni, 'CHO'" +
                         " WHERE @mot = 0 OR NOT EXISTS (SELECT 1 FROM dbo.HT_ZALO_TINNHAN WITH (UPDLOCK, HOLDLOCK) WHERE NguonId = @ni)",
                ("@i", id), ("@h", hoiThoaiId), ("@l", loai), ("@c", noiDung), ("@u", tepUrl), ("@t", Cat(tepTen, 500)), ("@g", nguoiGui), ("@n", nguon), ("@ni", nguonId), ("@mot", chiMotLan && nguonId != null)) == 0)
            { boQua = true; return null; }
            try
            {
                var msgId = Cat(gui(), 128);
                const string XONG = "UPDATE dbo.HT_ZALO_TINNHAN SET ZaloMsgId = NULLIF(@m, ''), TrangThai = 'DAGUI', NgayCapNhat = GETDATE() WHERE Id = @i";
                try { Chay(cn, XONG, ("@m", msgId), ("@i", id)); }
                catch (SqlException ex) when (ex.Number is 2601 or 2627)
                {   // webhook oa_send_* về trước đã ghi tin này (Nguon = OA) → bỏ bản đó, giữ bản có người gửi
                    Chay(cn, "DELETE dbo.HT_ZALO_TINNHAN WHERE ZaloMsgId = @m AND Nguon = 'OA'", ("@m", msgId));
                    Chay(cn, XONG, ("@m", msgId), ("@i", id));
                }
                Chay(cn, "UPDATE dbo.HT_ZALO_HOITHOAI SET TinCuoi = @c, TinCuoiLuc = GETDATE(), NgaySua = GETDATE() WHERE Id = @h", ("@c", Cat(loai == "text" ? noiDung : "[" + (loai == "image" ? "Ảnh" : "Tệp") + "] " + tepTen, 500)), ("@h", hoiThoaiId));
                return msgId ?? "";
            }
            catch (Exception ex)
            {
                Chay(cn, "UPDATE dbo.HT_ZALO_TINNHAN SET TrangThai = 'LOI', Loi = @l, NgayCapNhat = GETDATE() WHERE Id = @i", ("@l", Cat(ex.Message, 1000)), ("@i", id));
                return null;
            }
        }

        // ---------- người nhận báo «có tin Zalo mới»: CEO + người xử lý + người phụ trách ----------
        private static List<string> NguoiNhanHopThu(SqlConnection cn, JObject cfg, Guid? hoiThoaiId)
        {
            var ids = (cfg["NguoiXuLy"] as JArray ?? new JArray()).Select(x => x.ToString()).ToList();
            return Ds(cn, @"SELECT t.UserName FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.UserName = 'ceo'
                              OR t.Id IN (SELECT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@j))
                              OR t.Id = (SELECT NguoiPhuTrachId FROM dbo.HT_ZALO_HOITHOAI WHERE Id = @h))",
                    ("@j", new JArray(ids).ToString(Newtonsoft.Json.Formatting.None)), ("@h", hoiThoaiId))
                .Select(x => Convert.ToString(x["UserName"]) ?? "").Where(x => x != "").ToList();
        }
        private void BaoHopThu(SqlConnection cn, JObject cfg, IEnumerable<string> nguoi)
        {
            // Bản tin SignalR phát cho mọi trình duyệt (NotificationHub.SendMessage → Clients.All) → KHÔNG đưa tên/nội dung khách vào
            foreach (var u in nguoi.Distinct(StringComparer.OrdinalIgnoreCase))
                try { _hub.SendMessage(new MODELS.BASE.MODELNotification { NguoiNhan = u, NguoiGui = "Zalo OA", Message = "Có tin nhắn Zalo OA mới — mở Hộp thư Zalo OA để trả lời.", Action = "ZALO" }).GetAwaiter().GetResult(); } catch { }
        }

        // ================================================================ THÔNG BÁO QUA ZALO ================================================================
        /// <summary>Lời nhắc chuông (DUAN_THONGBAO_NHACVIEC) mới của nhân viên đã liên kết Zalo → gửi tin OA; ngoài 48 giờ thử ZNS (nếu cấu hình mẫu + SĐT).</summary>
        public int GuiThongBao()
        {
            using var cn = Mo();
            var cfg = DocKhoa(cn, "ZALO_OA");
            if (!B(cfg, "Bat") || !B(cfg, "GuiThongBao")) return 0;
            var tu = DateTime.TryParse(S(cfg, "GuiThongBaoTu"), out var t0) ? t0 : Gio();
            var loai = (cfg["LoaiNhac"] as JArray ?? new JArray("NHAC", "TAICHINH", "NHACNGAY")).ToString(Newtonsoft.Json.Formatting.None);
            var ds = Ds(cn, @"SELECT TOP 30 n.Id, n.TieuDe, n.Url, n.LoaiNhac, l.ZaloUserId, t.UserName, t.SoDienThoai, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen,
                    CASE WHEN n.LoaiNhac = N'TBNHANH' THEN (SELECT TOP 1 h.NoiDung FROM dbo.HT_TBNHANH h WHERE h.Id = TRY_CAST(JSON_VALUE(n.NoiDung, '$.TbId') AS UNIQUEIDENTIFIER)) END NoiDungTb
                FROM dbo.DUAN_THONGBAO_NHACVIEC n
                JOIN dbo.HT_ZALO_LIENKET l ON l.TaiKhoanId = n.UserId AND l.ZaloUserId IS NOT NULL AND l.NhanThongBao = 1
                JOIN dbo.TAIKHOAN t ON t.Id = n.UserId AND ISNULL(t.IsDeleted, 0) = 0
                WHERE n.NgayTao >= @tu AND n.NgayTao >= DATEADD(DAY, -2, GETDATE()) AND n.NgayNhac <= GETDATE() AND n.DaDoc = 0 AND (n.DaAn = 0 OR n.LoaiNhac = N'TBNHANH')
                  AND (n.LoaiNhac <> N'TBNHANH' OR EXISTS (SELECT 1 FROM dbo.HT_TBNHANH h WHERE h.Id = TRY_CAST(JSON_VALUE(n.NoiDung, '$.TbId') AS UNIQUEIDENTIFIER) AND h.IsDeleted = 0))
                  AND n.LoaiNhac IN (SELECT CONVERT(NVARCHAR(100), value) FROM OPENJSON(@loai))
                  AND NOT EXISTS (SELECT 1 FROM dbo.HT_ZALO_TINNHAN z WHERE z.NguonId = n.Id)
                ORDER BY n.NgayTao", ("@tu", tu), ("@loai", loai));
            if (ds.Count == 0) return 0;
            var token = AccessToken(cn); var goc = S(cfg, "DiaChiWeb").TrimEnd('/'); int n = 0;
            foreach (var d in ds)
            {
                var nid = (Guid)d["Id"]!; var zu = Convert.ToString(d["ZaloUserId"])!;
                var hid = HoiThoai(cn, zu, token);
                var url = Convert.ToString(d["Url"]) ?? ""; var link = url == "" ? "" : (url.StartsWith("http", StringComparison.OrdinalIgnoreCase) ? url : goc == "" ? "" : goc + "/" + url.TrimStart('/'));
                // 06/12 khuya — Thông báo nhanh: tin Zalo kèm nội dung (cắt 1.500 ký tự), không chỉ tiêu đề.
                var nd = (Convert.ToString(d.GetValueOrDefault("NoiDungTb")) ?? "").Trim();
                var chu = "🔔 SmartBee: " + Convert.ToString(d["TieuDe"]) + (nd != "" ? "\n" + Cat(nd, 1500) : "") + (link != "" ? "\n" + link : "");
                // chiMotLan: nhiều máy chủ cùng chạy → chỉ một máy nhận gửi lời nhắc này
                var kq = GhiGui(cn, hid, null, "THONGBAO", nid, "text", chu, () => GuiCs(token, zu, new JObject { ["text"] = Cat(chu, 2000) }), out var boQua, chiMotLan: true);
                if (boQua) continue;
                if (kq == null && S(cfg, "ZnsTemplateId") != "") GuiZns(cn, cfg, token, hid, nid, d, link);
                n++;
            }
            return n;
        }

        private static void GuiZns(SqlConnection cn, JObject cfg, string token, Guid hid, Guid nid, Dictionary<string, object?> d, string link)
        {
            var sdt = Regex.Replace(Convert.ToString(d["SoDienThoai"]) ?? "", @"\D", "");
            if (sdt.StartsWith("0")) sdt = "84" + sdt[1..];
            var duLieu = new JObject();
            foreach (var p in (cfg["ZnsThamSo"] as JObject ?? new JObject()).Properties())
                duLieu[p.Name] = Cat(p.Value.ToString().Replace("{TieuDe}", Convert.ToString(d["TieuDe"])).Replace("{HoTen}", Convert.ToString(d["HoTen"])).Replace("{Url}", link)
                                                   .Replace("{Ngay}", Gio().ToString("dd/MM/yyyy")).Replace("{Loai}", Convert.ToString(d["LoaiNhac"])), 200);
            GhiGui(cn, hid, null, "ZNS", nid, "zns", Convert.ToString(d["TieuDe"]), () =>
            {
                if (sdt.Length < 10) throw new Exception("Tài khoản chưa có số điện thoại hợp lệ để gửi ZNS.");
                var r = GoiZalo(HttpMethod.Post, ZNS, token, Json(new JObject { ["phone"] = sdt, ["template_id"] = S(cfg, "ZnsTemplateId"), ["template_data"] = duLieu, ["tracking_id"] = nid.ToString("N") }));
                var loi = LoiZalo(r); if (loi != "") throw new Exception(loi);
                return S(r["data"], "msg_id");
            });
        }

        // ================================================================ CẤU HÌNH (CEO) ================================================================
        private static readonly string[] BI_MAT = { "SecretKey", "OaSecretKey" };
        public object CauHinhDoc()
        {
            if (!LaCeo) throw new Exception("Chỉ CEO được xem cấu hình Zalo OA.");
            using var cn = Mo();
            var cfg = DocKhoa(cn, "ZALO_OA"); var tk = DocKhoa(cn, "ZALO_OA_TOKEN");
            foreach (var k in BI_MAT) { cfg["Co" + k] = S(cfg, k) != ""; cfg[k] = ""; }   // khoá bí mật không trả về trình duyệt
            return new
            {
                CauHinh = cfg,
                Token = new { CoAccessToken = S(tk, "AccessToken") != "", CoRefreshToken = S(tk, "RefreshToken") != "", HetHan = S(tk, "HetHan"), LamMoiLuc = S(tk, "LamMoiLuc"), Loi = S(tk, "Loi"), LoiLuc = S(tk, "LoiLuc"), RefreshNhapLuc = S(tk, "RefreshNhapLuc") },
                TaiKhoan = Ds(cn, @"SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, pb.TenGoi PhongBan FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                                    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY pb.TenGoi, t.Ten"),
                ThongKe = Ds(cn, @"SELECT (SELECT COUNT(*) FROM dbo.HT_ZALO_HOITHOAI) HoiThoai, (SELECT COUNT(*) FROM dbo.HT_ZALO_LIENKET WHERE ZaloUserId IS NOT NULL) LienKet,
                                   (SELECT MAX(NhanLuc) FROM dbo.HT_ZALO_WEBHOOK_LOG) WebhookCuoi, (SELECT COUNT(*) FROM dbo.HT_ZALO_TINNHAN WHERE Huong = 'OUT' AND TrangThai = 'LOI' AND NgayTao >= DATEADD(DAY, -7, GETDATE())) Loi7Ngay").FirstOrDefault(),
                Webhook = Ds(cn, "SELECT TOP 20 Id, SuKien, ChuKyHopLe, DaXuLy, Loi, NhanLuc, XuLyLuc FROM dbo.HT_ZALO_WEBHOOK_LOG ORDER BY Id DESC"),
                NhatKyGui = Ds(cn, @"SELECT TOP 30 z.NgayTao, z.Nguon, z.Loai, LEFT(z.NoiDung, 160) NoiDung, z.TrangThai, z.Loi, COALESCE(h.TenHienThi, h.ZaloUserId) Nguoi, t.UserName NguoiGui
                                     FROM dbo.HT_ZALO_TINNHAN z JOIN dbo.HT_ZALO_HOITHOAI h ON h.Id = z.HoiThoaiId LEFT JOIN dbo.TAIKHOAN t ON t.Id = z.NguoiGuiId
                                     WHERE z.Huong = 'OUT' ORDER BY z.NgayTao DESC")
            };
        }

        public object CauHinhLuu(string json)
        {
            if (!LaCeo) throw new Exception("Chỉ CEO được sửa cấu hình Zalo OA.");
            var moi = P(string.IsNullOrWhiteSpace(json) ? "{}" : json);
            using var cn = Mo();
            var cu = DocKhoa(cn, "ZALO_OA");
            var g = new JObject
            {
                ["Bat"] = B(moi, "Bat"),
                ["OaId"] = Cat(S(moi, "OaId").Trim(), 64), ["AppId"] = Cat(S(moi, "AppId").Trim(), 64),
                ["KiemChuKy"] = B(moi, "KiemChuKy", true),
                ["NguoiXuLy"] = new JArray((moi["NguoiXuLy"] as JArray ?? new JArray()).Select(x => x.ToString()).Where(x => Guid.TryParse(x, out _)).Distinct().Take(200)),
                ["GuiThongBao"] = B(moi, "GuiThongBao"),
                ["LoaiNhac"] = new JArray((moi["LoaiNhac"] as JArray ?? new JArray()).Select(x => Cat(x.ToString().Trim(), 50)).Where(x => x != "").Distinct().Take(30)),
                ["ZnsTemplateId"] = Cat(S(moi, "ZnsTemplateId").Trim(), 32),
                ["ZnsThamSo"] = moi["ZnsThamSo"] as JObject ?? new JObject(),
                ["DiaChiWeb"] = Cat(S(moi, "DiaChiWeb").Trim(), 300)
            };
            // khoá bí mật: để trống = giữ khoá cũ; tick «Xoá» = xoá
            foreach (var k in BI_MAT) g[k] = B(moi, "Xoa" + k) ? "" : S(moi, k).Trim() != "" ? Cat(S(moi, k).Trim(), 200) : S(cu, k);
            // bật gửi thông báo: chỉ gửi các lời nhắc phát sinh TỪ lúc bật (không gửi dồn lời nhắc cũ)
            g["GuiThongBaoTu"] = B(g, "GuiThongBao") ? (B(cu, "GuiThongBao") && S(cu, "GuiThongBaoTu") != "" ? S(cu, "GuiThongBaoTu") : Gio().ToString("yyyy-MM-ddTHH:mm:ss")) : "";
            GhiKhoa(cn, "ZALO_OA", g, Nguoi);
            // token nhập tay (lấy từ Zalo for Developers › API Explorer): có thì ghi đè cặp token
            var at = S(moi, "AccessToken").Trim(); var rt = S(moi, "RefreshToken").Trim();
            if (at != "" || rt != "")
            {
                var tk = DocKhoa(cn, "ZALO_OA_TOKEN");
                if (at != "") { tk["AccessToken"] = at; tk["HetHan"] = Gio().AddHours(24).ToString("yyyy-MM-ddTHH:mm:ss"); }
                if (rt != "") { tk["RefreshToken"] = rt; tk["RefreshNhapLuc"] = Gio().ToString("yyyy-MM-ddTHH:mm:ss"); if (at == "") tk["HetHan"] = Gio().ToString("yyyy-MM-ddTHH:mm:ss"); }   // chỉ có refresh → làm mới ngay ở lần chạy sau
                tk.Remove("Loi"); tk.Remove("LoiLuc");
                GhiKhoa(cn, "ZALO_OA_TOKEN", tk, Nguoi);
            }
            return new { DaLuu = true };
        }

        public object KiemTra()
        {
            if (!LaCeo) throw new Exception("Chỉ CEO được kiểm tra kết nối Zalo OA.");
            using var cn = Mo();
            var token = AccessToken(cn);
            var r = GoiZalo(HttpMethod.Get, API + "v2.0/oa/getoa", token);
            var loi = LoiZalo(r); if (loi != "") throw new Exception(loi);
            var d = r["data"];
            return new { TenOA = S(d, "name"), OaId = S(d, "oa_id"), MoTa = S(d, "description"), Anh = S(d, "avatar") };
        }

        // ================================================================ HỘP THƯ (CEO + người xử lý) ================================================================
        public object HopThu(string json)
        {
            var r = P(string.IsNullOrWhiteSpace(json) ? "{}" : json);
            using var cn = Mo();
            var cfg = DocKhoa(cn, "ZALO_OA"); var user = Nguoi; var me = TaiKhoanId(cn, user);
            if (!DuocXuLy(cfg, me, user)) throw new Exception("Bạn chưa được CEO giao xử lý hộp thư Zalo OA.");
            var lenh = S(r, "Lenh").ToUpperInvariant();
            Guid.TryParse(S(r, "HoiThoaiId"), out var hid);
            switch (lenh)
            {
                case "DS":
                    {
                        var loc = S(r, "Loc").ToUpperInvariant(); var tim = Cat(S(r, "Tim").Trim(), 100);
                        var ds = Ds(cn, @"SELECT TOP 300 h.Id, h.ZaloUserId, h.TenHienThi, h.AnhDaiDien, h.SoDienThoai, h.TinCuoi, h.TinCuoiLuc, h.SoChuaDoc, h.TrangThai, h.DangQuanTam,
                                   h.NguoiPhuTrachId, LTRIM(CONCAT(pt.HoLot, N' ', pt.Ten)) NguoiPhuTrach,
                                   CASE WHEN h.DangTraLoiLuc >= DATEADD(MINUTE, -2, GETDATE()) AND h.DangTraLoiId <> @me THEN LTRIM(CONCAT(dt.HoLot, N' ', dt.Ten)) END DangTraLoi,
                                   CAST(CASE WHEN h.TinKhachCuoiLuc >= DATEADD(HOUR, -48, GETDATE()) THEN 1 ELSE 0 END AS BIT) Trong48h,
                                   LTRIM(CONCAT(nv.HoLot, N' ', nv.Ten)) NhanVien
                            FROM dbo.HT_ZALO_HOITHOAI h
                            LEFT JOIN dbo.TAIKHOAN pt ON pt.Id = h.NguoiPhuTrachId LEFT JOIN dbo.TAIKHOAN dt ON dt.Id = h.DangTraLoiId
                            LEFT JOIN dbo.HT_ZALO_LIENKET l ON l.ZaloUserId = h.ZaloUserId LEFT JOIN dbo.TAIKHOAN nv ON nv.Id = l.TaiKhoanId
                            WHERE (@loc = '' OR @loc = 'TATCA' OR (@loc = 'CUATOI' AND h.NguoiPhuTrachId = @me) OR (@loc = 'CHUADOC' AND h.SoChuaDoc > 0) OR (@loc = 'MOI' AND h.TrangThai = 0)
                                   OR (@loc = 'DANGXL' AND h.TrangThai = 1) OR (@loc = 'DONG' AND h.TrangThai = 2))
                              AND (@tim = '' OR h.TenHienThi LIKE N'%' + @tim + N'%' OR h.SoDienThoai LIKE '%' + @tim + '%' OR h.TinCuoi LIKE N'%' + @tim + N'%')
                            ORDER BY ISNULL(h.TinCuoiLuc, h.NgayTao) DESC", ("@me", me), ("@loc", loc), ("@tim", tim));
                        var nxl = (cfg["NguoiXuLy"] as JArray ?? new JArray()).Select(x => x.ToString()).ToList();
                        return new
                        {
                            HoiThoai = ds, Ban = me, BatTichHop = B(cfg, "Bat"),
                            NguoiXuLy = Ds(cn, @"SELECT t.Id, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.UserName FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0
                                                 AND (t.UserName = 'ceo' OR t.Id IN (SELECT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@j))) ORDER BY t.Ten",
                                ("@j", new JArray(nxl).ToString(Newtonsoft.Json.Formatting.None)))
                        };
                    }
                case "TIN":
                    {
                        if (hid == Guid.Empty) throw new Exception("Chọn cuộc trò chuyện.");
                        Chay(cn, "UPDATE dbo.HT_ZALO_HOITHOAI SET SoChuaDoc = 0 WHERE Id = @h AND SoChuaDoc > 0", ("@h", hid));
                        var tin = Ds(cn, @"SELECT * FROM (SELECT TOP 150 z.Id, z.Huong, z.Loai, z.NoiDung, z.TepUrl, z.TepGoc, z.TepTen, z.Nguon, z.TrangThai, z.Loi, z.NgayTao,
                                              LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) NguoiGui
                                          FROM dbo.HT_ZALO_TINNHAN z LEFT JOIN dbo.TAIKHOAN t ON t.Id = z.NguoiGuiId WHERE z.HoiThoaiId = @h ORDER BY z.NgayTao DESC) x ORDER BY x.NgayTao", ("@h", hid));
                        return new { Tin = tin };
                    }
                case "GUI":
                    {
                        if (hid == Guid.Empty) throw new Exception("Chọn cuộc trò chuyện.");
                        if (!B(cfg, "Bat")) throw new Exception("Tích hợp Zalo OA đang tắt (CEO bật ở Cấu hình chung).");
                        var zu = MotGiaTri(cn, "SELECT ZaloUserId FROM dbo.HT_ZALO_HOITHOAI WHERE Id = @h", ("@h", hid)) as string ?? throw new Exception("Không tìm thấy cuộc trò chuyện.");
                        var token = AccessToken(cn);
                        var chu = Cat(S(r, "NoiDung").Trim(), 2000); var tep = r["Tep"] as JObject; string? msgId;
                        if (tep != null && S(tep, "Base64") != "")
                        {
                            var ten = Cat(Path.GetFileName(S(tep, "Ten")), 200); if (ten == "") ten = "tep";
                            var du = Convert.FromBase64String(S(tep, "Base64")); if (du.Length > 5_000_000) throw new Exception("Tệp quá 5 MB (giới hạn của Zalo OA).");
                            var anh = Regex.IsMatch(ten, @"\.(jpe?g|png|gif)$", RegexOptions.IgnoreCase);
                            if (!anh && !Regex.IsMatch(ten, @"\.(pdf|docx?|xlsx?|csv|txt|zip|rar)$", RegexOptions.IgnoreCase)) throw new Exception("Zalo OA chỉ nhận ảnh JPG/PNG/GIF hoặc tệp PDF, Word, Excel, CSV, TXT, ZIP.");
                            var luu = LuuTepGui(ten, du);
                            msgId = GhiGui(cn, hid, me, "TRALOI", null, anh ? "image" : "file", chu, () =>
                            {
                                var ma = TaiLen(token, anh ? "image" : "file", ten, du);
                                var m = anh
                                    ? new JObject { ["text"] = chu, ["attachment"] = new JObject { ["type"] = "template", ["payload"] = new JObject { ["template_type"] = "media", ["elements"] = new JArray(new JObject { ["media_type"] = "image", ["attachment_id"] = ma }) } } }
                                    : new JObject { ["attachment"] = new JObject { ["type"] = "file", ["payload"] = new JObject { ["token"] = ma } } };
                                if (!anh) m.Remove("text");
                                return GuiCs(token, zu, m);
                            }, luu, ten);
                        }
                        else
                        {
                            if (chu == "") throw new Exception("Nhập nội dung tin nhắn.");
                            msgId = GhiGui(cn, hid, me, "TRALOI", null, "text", chu, () => GuiCs(token, zu, new JObject { ["text"] = chu }));
                        }
                        Chay(cn, "UPDATE dbo.HT_ZALO_HOITHOAI SET TrangThai = CASE WHEN TrangThai = 0 THEN 1 ELSE TrangThai END, NguoiPhuTrachId = ISNULL(NguoiPhuTrachId, @me), DangTraLoiId = NULL, DangTraLoiLuc = NULL WHERE Id = @h", ("@me", me), ("@h", hid));
                        BaoHopThu(cn, cfg, NguoiNhanHopThu(cn, cfg, hid).Where(x => !string.Equals(x, user, StringComparison.OrdinalIgnoreCase)));
                        if (msgId == null)
                        {
                            var loi = MotGiaTri(cn, "SELECT TOP 1 Loi FROM dbo.HT_ZALO_TINNHAN WHERE HoiThoaiId = @h AND Huong = 'OUT' ORDER BY NgayTao DESC", ("@h", hid)) as string;
                            throw new Exception("Chưa gửi được: " + loi + (MotGiaTri(cn, "SELECT 1 FROM dbo.HT_ZALO_HOITHOAI WHERE Id = @h AND TinKhachCuoiLuc >= DATEADD(HOUR, -48, GETDATE())", ("@h", hid)) == null
                                ? " — khách không nhắn trong 48 giờ qua: Zalo chỉ cho gửi tin tư vấn trong 48 giờ kể từ tin cuối của khách, ngoài thời gian đó cần ZNS theo mẫu đã duyệt." : ""));
                        }
                        return new { DaGui = true };
                    }
                case "DANGTRALOI":
                    if (hid != Guid.Empty) Chay(cn, "UPDATE dbo.HT_ZALO_HOITHOAI SET DangTraLoiId = @me, DangTraLoiLuc = GETDATE() WHERE Id = @h AND (DangTraLoiId IS NULL OR DangTraLoiId = @me OR DangTraLoiLuc < DATEADD(MINUTE, -2, GETDATE()))", ("@me", me), ("@h", hid));
                    return new { Ok = true };
                case "TRANGTHAI":
                    {
                        var tt = int.TryParse(S(r, "TrangThai"), out var x) && x is >= 0 and <= 2 ? x : throw new Exception("Trạng thái không hợp lệ.");
                        Chay(cn, "UPDATE dbo.HT_ZALO_HOITHOAI SET TrangThai = @t, NgaySua = GETDATE() WHERE Id = @h", ("@t", tt), ("@h", hid));
                        return new { Ok = true };
                    }
                case "PHUTRACH":
                    {
                        Guid? nid = Guid.TryParse(S(r, "NguoiPhuTrachId"), out var g) ? g : null;
                        if (nid != null && !DuocXuLy(cfg, nid, Convert.ToString(MotGiaTri(cn, "SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @i", ("@i", nid))) ?? ""))
                            throw new Exception("Người phụ trách phải là CEO hoặc người xử lý hộp thư Zalo.");
                        Chay(cn, "UPDATE dbo.HT_ZALO_HOITHOAI SET NguoiPhuTrachId = @n, TrangThai = CASE WHEN TrangThai = 0 AND @n IS NOT NULL THEN 1 ELSE TrangThai END, NgaySua = GETDATE() WHERE Id = @h", ("@n", nid), ("@h", hid));
                        BaoHopThu(cn, cfg, NguoiNhanHopThu(cn, cfg, hid).Where(x => !string.Equals(x, user, StringComparison.OrdinalIgnoreCase)));
                        return new { Ok = true };
                    }
                case "HOSO":
                    {
                        var zu = MotGiaTri(cn, "SELECT ZaloUserId FROM dbo.HT_ZALO_HOITHOAI WHERE Id = @h", ("@h", hid)) as string ?? throw new Exception("Không tìm thấy cuộc trò chuyện.");
                        LayHoSo(cn, AccessToken(cn), zu);
                        return new { Ok = true };
                    }
                default: throw new Exception("Chức năng không hợp lệ.");
            }
        }

        private string LuuTepGui(string ten, byte[] du)
        {
            try
            {
                var thang = Gio().ToString("yyyyMM"); var mr = Path.GetExtension(ten).ToLowerInvariant();
                var thuMuc = Path.Combine(_env.ContentRootPath, "wwwroot", "Files", "Zalo", thang); Directory.CreateDirectory(thuMuc);
                var t = Guid.NewGuid().ToString("N") + mr; File.WriteAllBytes(Path.Combine(thuMuc, t), du);
                return "Files/Zalo/" + thang + "/" + t;
            }
            catch { return ""; }
        }

        // ================================================================ LIÊN KẾT ZALO CỦA TÔI (mọi tài khoản) ================================================================
        public object LienKet(string json)
        {
            var r = P(string.IsNullOrWhiteSpace(json) ? "{}" : json);
            using var cn = Mo();
            var user = Nguoi; var me = TaiKhoanId(cn, user) ?? throw new Exception("Vui lòng đăng nhập.");
            var cfg = DocKhoa(cn, "ZALO_OA"); var lenh = S(r, "Lenh").ToUpperInvariant();
            if (lenh == "MA")
            {
                if (!B(cfg, "Bat")) throw new Exception("Tích hợp Zalo OA chưa bật.");
                const string BANG = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; var ma = new string(Enumerable.Range(0, 6).Select(_ => BANG[RandomNumberGenerator.GetInt32(BANG.Length)]).ToArray());
                if (Chay(cn, "UPDATE dbo.HT_ZALO_LIENKET SET MaXacNhan = @m, MaHetHan = DATEADD(MINUTE, 30, GETDATE()), NgaySua = GETDATE() WHERE TaiKhoanId = @t", ("@m", ma), ("@t", me)) == 0)
                    Chay(cn, "INSERT dbo.HT_ZALO_LIENKET (TaiKhoanId, MaXacNhan, MaHetHan) VALUES (@t, @m, DATEADD(MINUTE, 30, GETDATE()))", ("@t", me), ("@m", ma));
            }
            else if (lenh == "HUY") Chay(cn, "UPDATE dbo.HT_ZALO_LIENKET SET ZaloUserId = NULL, LienKetLuc = NULL, MaXacNhan = NULL, MaHetHan = NULL, NgaySua = GETDATE() WHERE TaiKhoanId = @t", ("@t", me));
            else if (lenh == "THONGBAO") Chay(cn, "UPDATE dbo.HT_ZALO_LIENKET SET NhanThongBao = @b, NgaySua = GETDATE() WHERE TaiKhoanId = @t", ("@b", B(r, "Bat", true)), ("@t", me));
            var l = Ds(cn, "SELECT ZaloUserId, LienKetLuc, NhanThongBao, CASE WHEN MaHetHan >= GETDATE() THEN MaXacNhan END Ma, CASE WHEN MaHetHan >= GETDATE() THEN MaHetHan END MaHetHan FROM dbo.HT_ZALO_LIENKET WHERE TaiKhoanId = @t", ("@t", me)).FirstOrDefault();
            return new
            {
                BatTichHop = B(cfg, "Bat"), OaId = S(cfg, "OaId"), GuiThongBao = B(cfg, "GuiThongBao"),
                DaLienKet = l?["ZaloUserId"] != null, LienKetLuc = l?["LienKetLuc"], NhanThongBao = l == null || Convert.ToBoolean(l["NhanThongBao"]),
                Ma = l?["Ma"], MaHetHan = l?["MaHetHan"], CoHopThu = DuocXuLy(cfg, me, user), LaCeo = LaCeo
            };
        }
    }

    /// <summary>Chạy nền: xử lý hàng đợi webhook (đánh thức ngay khi nhận), gửi thông báo qua Zalo mỗi phút, làm mới token mỗi giờ.
    /// Tắt hẳn: appsettings "Zalo:Bat": false.</summary>
    public class ZaloScheduler : BackgroundService
    {
        private static readonly SemaphoreSlim _danh = new(0, 1);
        public static void DanhThuc() { try { if (_danh.CurrentCount == 0) _danh.Release(); } catch (SemaphoreFullException) { } }
        private readonly IServiceScopeFactory _scope; private readonly IConfiguration _config;
        public ZaloScheduler(IServiceScopeFactory scope, IConfiguration config) { _scope = scope; _config = config; }
        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            if (string.Equals(_config["Zalo:Bat"], "false", StringComparison.OrdinalIgnoreCase)) return;
            try { await Task.Delay(TimeSpan.FromSeconds(45), stop); } catch (TaskCanceledException) { return; }
            DateTime lanToken = DateTime.MinValue, lanThongBao = DateTime.MinValue;
            while (!stop.IsCancellationRequested)
            {
                try
                {
                    using var s = _scope.CreateScope(); var z = s.ServiceProvider.GetRequiredService<IZaloService>();
                    try { z.XuLyWebhook(); } catch { /* bảng chưa có / mất kết nối: lần sau */ }
                    // 14/12/2026 (Đợt 0): gửi thông báo dưới khoá một máy (tránh hai bản BE gửi trùng tin), chỉ ghi nhật ký khi lỗi
                    if (DateTime.UtcNow - lanThongBao >= TimeSpan.FromMinutes(1)) { lanThongBao = DateTime.UtcNow; try { KhoaJob.Chay(s.ServiceProvider, "zalo-gui", () => z.GuiThongBao(), chiGhiLoi: true); } catch { } }
                    if (DateTime.UtcNow - lanToken >= TimeSpan.FromHours(1)) { lanToken = DateTime.UtcNow; try { z.LamMoiToken(false); } catch { /* lỗi đã ghi vào ZALO_OA_TOKEN.Loi */ } }
                }
                catch { }
                try { await _danh.WaitAsync(TimeSpan.FromSeconds(30), stop); } catch (OperationCanceledException) { return; }
            }
        }
    }
}
