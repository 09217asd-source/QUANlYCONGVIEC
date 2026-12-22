using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.HETHONG
{
    // NÂNG CẤP THEO DÕI SỬ DỤNG (05/12/2026): ghi mỗi lượt mở màn/chức năng (fire-and-forget) + màn thống kê
    // chức năng dùng nhiều nhất / ít nhất, theo người, theo ngày. Cùng nhóm Nhật ký hệ thống.
    // POST /Nhatky/GhiSuDung  ·  GET /NhatKy/TheoDoiSuDung  ·  POST /NhatKy/TdsdApi/{thong-ke} → BE api/theodoisudung/{id}.
    public partial class NhatKyController
    {
        private static readonly HashSet<string> _tdsdApi = new(StringComparer.OrdinalIgnoreCase) { "thong-ke", "caidat-vung" };   // 14/12/2026: caidat-vung = ngôn ngữ / múi giờ của chính mình (sb-ngonngu.js)

        public IActionResult TheoDoiSuDung()
            => View("~/Views/HeThong/NhatKy/TheoDoiSuDung.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        // Ghi 1 lượt dùng — fire-and-forget: luôn trả 204, không bao giờ làm hỏng trang đang mở.
        [HttpPost]
        [IgnoreAntiforgeryToken]
        public async Task<IActionResult> GhiSuDung()
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var t = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                string? url = t.TryGetProperty("Url", out var u) ? u.GetString() : (t.TryGetProperty("url", out var u2) ? u2.GetString() : null);
                string? tieuDe = t.TryGetProperty("TieuDe", out var td) ? td.GetString() : (t.TryGetProperty("tieuDe", out var td2) ? td2.GetString() : null);
                if (!string.IsNullOrWhiteSpace(url))
                    await PostAPIAsync("theodoisudung/ghi", new { Url = url, TieuDe = tieuDe });
            }
            catch { /* nuốt mọi lỗi: theo dõi không được phép ảnh hưởng người dùng */ }
            return NoContent();
        }

        [HttpPost]
        public async Task<IActionResult> TdsdApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_tdsdApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("theodoisudung/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
