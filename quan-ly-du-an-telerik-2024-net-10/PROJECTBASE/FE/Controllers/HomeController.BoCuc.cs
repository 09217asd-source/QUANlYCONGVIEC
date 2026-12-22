using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 07/12/2026 — MẪU BỐ CỤC GIAO DIỆN THEO VỊ TRÍ VIỆC LÀM (DOCUMENTS/HeThong/mau_bocuc_vitri_07-12.sql, BE api/vitrivieclam/bocuc-*).
    // /Home/BoCucApi/{id} — mọi người đăng nhập, chỉ cho CHÍNH MÌNH:
    //   cuatoi    : mẫu đang áp (vị trí → chức vụ → loại NV → phòng ban → chung) + bố cục riêng, ĐÃ LỌC THEO QUYỀN: màn đầu / lối tắt trỏ tới màn
    //               không có quyền Xem tự rơi khỏi mẫu (cùng luật /Home/QuyenUrl) — mẫu không bao giờ làm hiện mục ngoài quyền.
    //   rieng-luu : lưu ghim / thứ tự riêng (ghi lịch sử, phục hồi được) · rieng-xoa : «Về mẫu của vị trí».
    // Dùng ở: Login (màn mở đầu), trang chủ (tab đầu + thứ tự khối Bàn làm việc + dải lối tắt điện thoại), sb-khung.js (ghim đầu menu) — wwwroot/js/sb-bocuc.js.
    public partial class HomeController
    {
        private static readonly Dictionary<string, string> _bcApi = new(StringComparer.OrdinalIgnoreCase)
            { ["cuatoi"] = "CUATOI", ["rieng-luu"] = "RIENG_LUU", ["rieng-xoa"] = "RIENG_XOA" };

        [HttpPost]
        public async Task<IActionResult> BoCucApi(string id)
        {
            try
            {
                if (string.Equals(id, "goiy", StringComparison.OrdinalIgnoreCase)) return await GoiYTrangChu();
                if (string.IsNullOrWhiteSpace(id) || !_bcApi.TryGetValue(id, out var tt)) throw new Exception("Chức năng không hợp lệ.");
                string json = "{}";
                if (tt == "RIENG_LUU")
                {
                    string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                    var vao = JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                    if (vao["NoiDung"] is not JObject nd) throw new Exception("Thiếu nội dung bố cục.");
                    json = new JObject { ["NoiDung"] = GonRieng(nd) }.ToString(Formatting.None);
                }
                var r = await PostAPIAsync("vitrivieclam/bocuc-cuatoi", new { ThaoTac = tt, Json = json });
                if (!r.Status) throw new Exception(r.Message);
                if (tt != "CUATOI") return Json(new { IsSuccess = true });

                var B = (JObject.Parse(r.Data?.ToString() ?? "{}")["B"] as JArray) ?? new JArray();
                var dong = (B.ElementAtOrDefault(0) as JArray)?.FirstOrDefault() as JObject ?? new JObject();
                var rieng = (B.ElementAtOrDefault(1) as JArray)?.FirstOrDefault() as JObject;
                var mau = DocJ((string?)dong["NoiDung"]);
                var ndRieng = rieng == null ? null : DocJ((string?)rieng["NoiDung"]);
                var hieuLuc = (JObject)mau.DeepClone();
                if (ndRieng != null) foreach (var p in ndRieng.Properties()) hieuLuc[p.Name] = p.Value.DeepClone();   // riêng ghi đè từng phần, phần không có lấy theo mẫu

                // lọc theo quyền: một lần hỏi cho mọi đường dẫn
                var dsUrl = new[] { mau, hieuLuc }.SelectMany(o => new[] { (string?)o["ManDau"], (string?)o["ManDauDt"] }
                    .Concat((o["LoiTat"] as JArray ?? new JArray()).Select(x => (string?)x["href"]))).Where(u => !string.IsNullOrEmpty(u)).Select(KhoaUrl).Where(k => k != null).Distinct().ToList();
                var an = UrlBiAn(dsUrl!);
                LocQuyen(mau, an); LocQuyen(hieuLuc, an); if (ndRieng != null) LocQuyen(ndRieng, an);

                return Content(JsonConvert.SerializeObject(new
                {
                    IsSuccess = true,
                    Data = new
                    {
                        Mau = new { Id = (int?)dong["MauId"], Ma = (string?)dong["Ma"], Ten = (string?)dong["Ten"], Nguon = (string?)dong["Nguon"], NguonTen = (string?)dong["NguonTen"],
                                    TenChucVu = (string?)dong["TenChucVu"], TenPhongBan = (string?)dong["TenPhongBan"] },
                        BoCuc = hieuLuc, MauGoc = mau, Rieng = ndRieng, CoRieng = ndRieng != null, NgaySuaRieng = (DateTime?)rieng?["NgaySua"],
                        CoSua = (bool?)dong["CoSua"] ?? false
                    }
                }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // khoá đường dẫn KHÔNG có quyền Xem: cùng luật /Home/QuyenUrl + vỏ phân hệ (/Luong/…, /KeToan/…) xét theo màn gốc của phân hệ (Lương = payroll)
        private HashSet<string> UrlBiAn(List<string> dsKhoa)
        {
            var an = new HashSet<string>(DsUrlKhongQuyen(dsKhoa, null));
            foreach (var k in dsKhoa)
            {
                var seg0 = k.Split('/')[0];
                if (MODELS.COMMON.PhanHeQuyen.DanhSach.TryGetValue(seg0, out var cfg) && base.GetPhanQuyen(cfg.Goc)?.IsXem != true) an.Add(k);
            }
            return an;
        }

        // 07/12/2026 — TRANG CHỦ «HÔM NAY» TỰ HỌC: /Home/BoCucApi/goiy { Local:[{Url,Ten,Diem,SoLan}] }
        // = chức năng chính mình dùng nhiều + gần đây (nhật ký máy chủ HT_SUDUNG_LOG qua api/theodoisudung/goi-y, mọi thiết bị) gộp bộ đếm trên máy
        // (sb-theodoi.js, dùng khi máy chủ chưa có / lỗi) → bỏ màn không có quyền Xem → tối đa 12, điểm cao trước. Ghim / ẩn gợi ý: bố cục riêng (LoiTat / AnGoiY).
        private async Task<IActionResult> GoiYTrangChu()
        {
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            JObject vao; try { vao = JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body); } catch { vao = new JObject(); }
            static string? Chuan(string? u)
            {
                if (string.IsNullOrWhiteSpace(u) || !u.StartsWith("/") || u.StartsWith("//") || u.StartsWith("/\\") || u.IndexOfAny(new[] { '<', '>', '"', '\'', ':' }) >= 0) return null;
                var p = "/" + string.Join("/", u.Split('?', '#')[0].ToLowerInvariant().Split('/', StringSplitOptions.RemoveEmptyEntries));
                if (p.EndsWith("/index")) p = p[..^6];
                return p is "/" or "" or "/home" or "/xulycongviec" || p.StartsWith("/account") ? null : p;
            }
            var gop = new Dictionary<string, (string? Ten, decimal Diem, int SoLan, bool MayChu)>();
            void Them(string? url, string? ten, decimal diem, int soLan, bool mayChu)
            {
                var k = Chuan(url); if (k == null || diem <= 0) return;
                ten = string.IsNullOrWhiteSpace(ten) ? null : ten.Trim(); if (ten?.Length > 80) ten = ten[..80];
                if (gop.TryGetValue(k, out var c)) gop[k] = (c.Ten ?? ten, Math.Max(c.Diem, diem), Math.Max(c.SoLan, soLan), c.MayChu || mayChu);
                else gop[k] = (ten, diem, soLan, mayChu);
            }
            var coMayChu = false;
            try
            {
                var r = await PostAPIAsync("theodoisudung/goi-y", new { Top = 30 });
                if (r.Status && r.Data != null)
                    foreach (var x in JArray.Parse(r.Data.ToString() ?? "[]").OfType<JObject>())
                    { coMayChu = true; Them((string?)x["Url"], (string?)x["TieuDe"], (decimal?)x["Diem"] ?? 0, (int?)x["SoLan"] ?? 0, true); }
            }
            catch { }
            if (vao["Local"] is JArray loc)
                foreach (var x in loc.OfType<JObject>().Take(60)) Them((string?)x["Url"], (string?)x["Ten"], Math.Min((decimal?)x["Diem"] ?? 0, 1000), Math.Min((int?)x["SoLan"] ?? 0, 100000), false);
            var dsKhoa = gop.Keys.Select(k => KhoaUrl(k)).Where(k => k != null).Distinct().ToList();
            var an = dsKhoa.Count == 0 ? new HashSet<string>() : UrlBiAn(dsKhoa!);
            var kq = gop.Where(p => { var k = KhoaUrl(p.Key); return k != null && !an.Contains(k); })
                        .OrderByDescending(p => p.Value.Diem).ThenByDescending(p => p.Value.SoLan).Take(12)
                        .Select(p => new { Url = p.Key, Ten = p.Value.Ten, p.Value.SoLan, Diem = Math.Round(p.Value.Diem, 3) }).ToList();
            return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Data = new { DanhSach = kq, NguonMayChu = coMayChu } }), "application/json; charset=utf-8");
        }

        private static JObject DocJ(string? s) { try { return string.IsNullOrWhiteSpace(s) ? new JObject() : JObject.Parse(s); } catch { return new JObject(); } }

        // "/QuanLyChi/Index?x=1" → "quanlychi/index" (khoá như sbAnKhongQuyen gửi lên QuyenUrl); không phải đường dẫn nội bộ → null
        private static string? KhoaUrl(string? u)
        {
            if (string.IsNullOrWhiteSpace(u) || !u.StartsWith("/") || u.StartsWith("//") || u.StartsWith("/\\")) return null;
            var p = u.Split('?', '#')[0].Trim('/').ToLowerInvariant().Split('/', StringSplitOptions.RemoveEmptyEntries);
            return p.Length == 0 ? null : string.Join("/", p.Take(2));
        }

        private static void LocQuyen(JObject o, HashSet<string> an)
        {
            bool BiAn(string? u) { var k = KhoaUrl(u); return k == null || an.Contains(k); }
            foreach (var f in new[] { "ManDau", "ManDauDt" }) if (o[f] != null && BiAn((string?)o[f])) o.Remove(f);
            if (o["LoiTat"] is JArray lt) o["LoiTat"] = new JArray(lt.OfType<JObject>().Where(x => !BiAn((string?)x["href"])));
        }

        // bố cục riêng chỉ nhận các trường của mẫu (SP kiểm tiếp đường dẫn / mã khối)
        private static JObject GonRieng(JObject nd)
        {
            var o = new JObject();
            foreach (var f in new[] { "ManDau", "ManDauDt", "Kho" }) if (nd[f]?.Type == JTokenType.String) o[f] = ((string?)nd[f])?.Trim();
            if (nd["MoGanNhat"]?.Type == JTokenType.Boolean && (bool)nd["MoGanNhat"]!) o["MoGanNhat"] = true;   // «Trang dùng lần trước»
            if (nd["KhoiBan"] is JArray kb) o["KhoiBan"] = new JArray(kb.Where(x => x.Type == JTokenType.String).Take(30));
            if (nd["AnGoiY"] is JArray ag) o["AnGoiY"] = new JArray(ag.Where(x => x.Type == JTokenType.String).Select(x => ((string?)x ?? "").Trim().ToLowerInvariant())
                .Where(x => x.StartsWith("/") && !x.StartsWith("//") && x.Length <= 300 && x.IndexOfAny(new[] { '<', '>', '"', '\'', ':' }) < 0).Distinct().Take(40));   // 07/12: «Không gợi ý nữa» ở trang chủ tự học
            if (nd["LoiTat"] is JArray lt) o["LoiTat"] = new JArray(lt.OfType<JObject>().Take(12).Select(x => new JObject { ["href"] = (string?)x["href"], ["ten"] = ((string?)x["ten"] ?? "").Trim() }));
            return o;
        }
    }
}
