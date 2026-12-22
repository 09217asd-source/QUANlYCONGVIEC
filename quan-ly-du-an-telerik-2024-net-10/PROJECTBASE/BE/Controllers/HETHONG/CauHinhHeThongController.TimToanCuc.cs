using BE.Controllers.DUAN;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Caching.Memory;
using MODELS.COMMON;
using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Threading.Tasks;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 15/12/2026 — TÌM KIẾM TOÀN CỤC (Ctrl+K) Đợt 1. Một lần gọi → Dự án & Hợp đồng · Công việc · Nhân sự · Tệp đính kèm (sp_HT_TimToanCuc, CHỈ ĐỌC).
    //  - Danh tính lấy từ token. Cờ quyền tính ở đây bằng ĐÚNG hàm quyền của màn gốc; FE chỉ gửi chữ cần tìm — gửi thêm gì cũng bị bỏ qua.
    //  - Mọi tài khoản đăng nhập gọi được (ActionType.NONE), không quyền mới: nhóm nào không có quyền Xem màn gốc thì không trả nhóm đó.
    //  - 4 nhóm chạy song song, mỗi nhóm một kết nối (KetNoiSql.Tao → RLS đơn vị). Nhóm lỗi → bỏ nhóm đó, ghi nhật ký BE, các nhóm khác vẫn có.
    //  - Gõ sai chính tả (không nhóm nào có kết quả) → dò tên gần đúng trong danh sách người dùng ĐƯỢC THẤY, ghi rõ GanDung = true.
    public partial class CauHinhHeThongController
    {
        private static readonly HashSet<string> TU_CHUNG = new() { "hd", "da", "file", "tep" };
        private static readonly string[] CUM_CHUNG = { "hop dong", "du an", "cong viec", "nhan su", "nhan vien", "tai lieu", "chung tu" };

        [HttpPost, Route("tim-toancuc")]
        [RequestSizeLimit(8 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> TimToanCuc()
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body, Encoding.UTF8)) body = await sr.ReadToEndAsync();
                var vao = JsonSerializer.Deserialize<JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                // FE gửi bằng PostAsJsonAsync → tên thuộc tính thành chữ thường đầu («chu»); nhận cả hai cách viết
                var chu = vao.ValueKind == JsonValueKind.Object && (vao.TryGetProperty("chu", out var c) || vao.TryGetProperty("Chu", out c)) && c.ValueKind == JsonValueKind.String ? c.GetString() ?? "" : "";
                var tu = TachTuTim(chu);
                if (tu.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Gõ ít nhất 2 ký tự để tìm."));

                var nguoi = SpJsonCong.NguoiDung(this);
                if (nguoi == "") return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Cần đăng nhập."));
                var co = CoTimToanCuc();
                var chuoi = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>().DecryptText(
                    HttpContext.RequestServices.GetRequiredService<IConfiguration>().GetConnectionString("DatabaseContext"));

                var da = co["DuAn"] ? Nhom("da") : Rong();
                var cv = co["CongViec"] ? Nhom("cv") : Rong();
                var ns = co["NhanSu"] ? Nhom("ns") : Rong();
                var hs = co["HoSo"] || co["VanBan"] ? Nhom("hs") : Rong();
                await Task.WhenAll(da, cv, ns, hs);

                var duAn = Mang(da.Result, "DuAn"); var nhanSu = Mang(ns.Result, "NhanSu");
                bool ganDa = false, ganNs = false;
                // chỉ dò gần đúng khi KHÔNG nhóm nào khớp đúng chữ — kết quả gần giống không được đứng trên kết quả đúng
                if (duAn.Count == 0 && nhanSu.Count == 0 && Mang(cv.Result, "CongViec").Count == 0 && Mang(cv.Result, "Tep").Count == 0 && Mang(hs.Result, "Tep").Count == 0 && (co["DuAn"] || co["NhanSu"]))
                {
                    var (idDa, idNs) = await GanDung(chuoi, nguoi, co, tu, co["DuAn"], co["NhanSu"]);
                    var t1 = idDa.Length > 0 ? GoiTim(chuoi, nguoi, new { Nhom = "da", So = 5, Co = co, DaIds = idDa }) : Rong();
                    var t2 = idNs.Length > 0 ? GoiTim(chuoi, nguoi, new { Nhom = "ns", So = 5, Co = co, NsIds = idNs }) : Rong();
                    await Task.WhenAll(t1, t2);
                    if (idDa.Length > 0) { duAn = Mang(t1.Result, "DuAn"); ganDa = duAn.Count > 0; }
                    if (idNs.Length > 0) { nhanSu = Mang(t2.Result, "NhanSu"); ganNs = nhanSu.Count > 0; }
                }
                // tệp của công việc (nhóm cv) + hồ sơ / văn bản (nhóm hs): khớp cả cụm trước, mới trước
                var tep = Mang(cv.Result, "Tep").Concat(Mang(hs.Result, "Tep"))
                    .OrderBy(x => x.TryGetProperty("Hang", out var h) && h.TryGetInt32(out var n) ? n : 9)
                    .ThenByDescending(x => x.TryGetProperty("Ngay", out var g) ? g.GetString() ?? "" : "", StringComparer.Ordinal).Take(5).ToList();

                return Ok(new ApiOkResponse(new { DuAn = duAn, CongViec = Mang(cv.Result, "CongViec"), NhanSu = nhanSu, Tep = tep, GanDungDuAn = ganDa, GanDungNhanSu = ganNs }));

                Task<JsonElement?> Nhom(string ma) => GoiTim(chuoi, nguoi, new { Nhom = ma, Tu = tu, So = 5, Co = co });
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / Lỗi tìm kiếm toàn cục", HttpContext.User.Identity?.Name), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Không tìm được lúc này — thử lại."));
            }
        }

        private static Task<JsonElement?> Rong() => Task.FromResult<JsonElement?>(null);

        private static List<JsonElement> Mang(JsonElement? x, string ten) =>
            x is { ValueKind: JsonValueKind.Object } o && o.TryGetProperty(ten, out var a) && a.ValueKind == JsonValueKind.Array ? a.EnumerateArray().ToList() : new();

        /// <summary>Một nhóm = một kết nối riêng. Lỗi → null (bỏ nhóm), không làm hỏng các nhóm khác.</summary>
        private async Task<JsonElement?> GoiTim(string chuoi, string nguoi, object thamSo, string lenh = "tim")
        {
            try
            {
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(chuoi);
                await cn.OpenAsync();
                using var cmd = new SqlCommand("dbo.sp_HT_TimToanCuc", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 15 };
                cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 20).Value = lenh;
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = JsonSerializer.Serialize(thamSo);
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                var sb = new StringBuilder();
                using (var rd = await cmd.ExecuteReaderAsync()) while (await rd.ReadAsync()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0));
                return sb.Length == 0 ? null : JsonSerializer.Deserialize<JsonElement>(sb.ToString());
            }
            catch (Exception ex) { LogError("sp_HT_TimToanCuc / " + lenh, ex); return null; }
        }

        /// <summary>Cờ quyền theo màn gốc. Nhớ 30 giây / người (bằng thời hạn kiểm phiên KiemPhienTaiKhoan) để gõ liên tục không tính lại.</summary>
        private Dictionary<string, bool> CoTimToanCuc()
        {
            var http = HttpContext;
            var cache = http.RequestServices.GetRequiredService<IMemoryCache>();
            // khoá gồm cả token: «làm thay», đổi đơn vị, đăng nhập lại đều tính lại; X-SB-PH đổi màn xét quyền nên cũng nằm trong khoá
            var khoa = "timtoancuc:" + http.Request.Host + ":" + (http.User.Identity?.Name ?? "") + ":" + http.Request.Headers.Authorization.ToString().GetHashCode()
                     + ":" + http.Request.Headers["X-SB-PH"].ToString() + ":" + string.Join("|", http.User.Claims.Select(x => x.Value)).GetHashCode();
            if (cache.TryGetValue(khoa, out Dictionary<string, bool>? cu) && cu != null) return cu;

            bool Xem(params string[] man) => man.Any(m => AttributePermission.CoQuyen(http, m, ActionType.XEM));
            bool daHet = Thu(() => QuanLyDuAnController.XemToanBoDuAn(http));
            bool xemDa = daHet || Xem("quanlyduan");
            var kq = new Dictionary<string, bool>
            {
                ["DuAn"] = xemDa,
                ["DaHet"] = daHet,
                ["HopDong"] = xemDa && Thu(() => QuanLyDuAnController.CanViewProjectContract(http)),
                ["QuyThuong"] = xemDa && Xem("chiphiduan"),
                ["QuyMoi"] = Xem("quanlyduan") && Thu(() => ChiPhiPhanCap.MoiDuAn(http)),
                ["CongViec"] = Xem("quanlycongviec", "xulycongviec"),
                ["NhanSu"] = Xem("thongtinnhansu"),
                ["HoSo"] = Xem("cayhosoduan", "hosoduan"),
                ["VanBan"] = Xem("quanlyvanban", "quanlyvanbanden", "quanlyvanbandi"),
            };
            cache.Set(khoa, kq, TimeSpan.FromSeconds(30));
            return kq;

            static bool Thu(Func<bool> f) { try { return f(); } catch { return false; } }   // không xác định được → coi như không có quyền
        }

        /// <summary>Tách chữ tìm: tối đa 6 từ; từ chung («hợp đồng 104», «dự án …») bỏ khi còn từ khác để số / tên riêng quyết định kết quả.</summary>
        private static string[] TachTuTim(string chu)
        {
            chu = new string((chu ?? "").Where(x => !char.IsControl(x)).ToArray()).Trim();
            if (chu.Length > 120) chu = chu[..120];
            if (chu.Length < 2) return Array.Empty<string>();
            var tu = chu.Split(new[] { ' ', ',', ';' }, StringSplitOptions.RemoveEmptyEntries).ToList();
            var tr = tu.Select(BoDauTim).ToList();
            var giu = new List<string>();
            for (int i = 0; i < tu.Count; i++)
            {
                if (i + 1 < tu.Count && CUM_CHUNG.Contains(tr[i] + " " + tr[i + 1])) { i++; continue; }
                if (TU_CHUNG.Contains(tr[i])) continue;
                giu.Add(tu[i]);
            }
            return (giu.Count > 0 && giu.Sum(x => x.Length) >= 2 ? giu : tu).Take(6).ToArray();
        }

        private static string BoDauTim(string s)
        {
            var sb = new StringBuilder(s.Length);
            foreach (var ch in s.Normalize(NormalizationForm.FormD))
                if (CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark) sb.Append(ch is 'đ' or 'Đ' ? 'd' : char.ToLowerInvariant(ch));
            return sb.ToString();
        }

        /// <summary>Gần đúng: mọi từ gõ vào phải giống một từ trong tên (sai ≤ 1 ký tự với từ 4–6 chữ, ≤ 2 với từ dài hơn; từ ngắn phải đúng phần đầu).</summary>
        private async Task<(string[] Da, string[] Ns)> GanDung(string chuoi, string nguoi, Dictionary<string, bool> co, string[] tu, bool canDa, bool canNs)
        {
            var q = tu.Select(BoDauTim).Where(x => x.Length > 0).ToArray();
            if (q.Length == 0 || q.All(x => x.Length < 4) || q.Any(x => x.Any(char.IsDigit))) return (Array.Empty<string>(), Array.Empty<string>());   // số / mã: không đoán
            var cache = HttpContext.RequestServices.GetRequiredService<IMemoryCache>();
            var khoa = "timtoancuc-uv:" + nguoi + ":" + HttpContext.Request.Headers.Authorization.ToString().GetHashCode() + ":" + HttpContext.Request.Host;
            if (!cache.TryGetValue(khoa, out (List<(string Id, string[] Tu)> Da, List<(string Id, string[] Tu)> Ns) uv))
            {
                var r = await GoiTim(chuoi, nguoi, new { Co = co }, "ung-vien");
                uv = (Doc("Da"), Doc("Ns"));
                if (r != null) cache.Set(khoa, uv, TimeSpan.FromSeconds(60));
                List<(string, string[])> Doc(string ten) => Mang(r, ten).Select(x => (x.GetProperty("Id").GetString() ?? "",
                    BoDauTim(x.TryGetProperty("Ten", out var t) ? t.GetString() ?? "" : "").Split(new[] { ' ', ',', '.', '(', ')', '-', '/', '"' }, StringSplitOptions.RemoveEmptyEntries))).ToList();
            }
            return (canDa ? Chon(uv.Da) : Array.Empty<string>(), canNs ? Chon(uv.Ns) : Array.Empty<string>());

            string[] Chon(List<(string Id, string[] Tu)> ds) => ds.Select(x => (x.Id, D: Diem(x.Tu))).Where(x => x.D >= 0).OrderBy(x => x.D).Take(5).Select(x => x.Id).ToArray();
            int Diem(string[] ten)
            {
                int tong = 0;
                foreach (var t in q)
                {
                    int cho = t.Length >= 7 ? 2 : t.Length >= 4 ? 1 : 0, tot = int.MaxValue;
                    foreach (var x in ten)
                    {
                        if (x.StartsWith(t, StringComparison.Ordinal)) { tot = 0; break; }
                        if (cho > 0 && Math.Abs(x.Length - t.Length) <= cho) tot = Math.Min(tot, KhoangCach(t, x));
                    }
                    if (tot > cho) return -1;
                    tong += tot;
                }
                return tong;
            }
        }

        /// <summary>Khoảng cách chỉnh sửa, đảo hai ký tự liền nhau tính 1 (lỗi gõ hay gặp: «ngheip»).</summary>
        private static int KhoangCach(string a, string b)
        {
            var d = new int[a.Length + 1, b.Length + 1];
            for (int i = 0; i <= a.Length; i++) d[i, 0] = i;
            for (int j = 0; j <= b.Length; j++) d[0, j] = j;
            for (int i = 1; i <= a.Length; i++)
                for (int j = 1; j <= b.Length; j++)
                {
                    d[i, j] = Math.Min(Math.Min(d[i - 1, j] + 1, d[i, j - 1] + 1), d[i - 1, j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1));
                    if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) d[i, j] = Math.Min(d[i, j], d[i - 2, j - 2] + 1);
                }
            return d[a.Length, b.Length];
        }
    }
}
